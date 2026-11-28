// src/lib/auth.ts
// NextAuth configuration for BHBC Members Portal
// Handles user authentication, JWT token generation, and session management
// Uses credentials provider to authenticate against Postgres (member login).
// Club login (a separate 'Club' role, was a Sheets-only fallback here) has been
// removed entirely — Rowland is moving to a token-based access design instead
// (see specs/Planning_next_year_s_fixture_contacts.md), so it was never migrated.

import { NextAuthOptions } from 'next-auth';
import CredentialsProvider from 'next-auth/providers/credentials';
import { authenticateUser } from './auth-supabase';
import { getUserByUsername } from './members-supabase';
import { canImpersonate } from './buddies-supabase';
import { clearColumnMapCache } from './sheets';
import { parseRoles, hasRole } from './role-utils';
import { isDeviceTrusted } from './bar-devices-supabase';

// Every role's expiry policy in the session() callback below signals expiry by
// throwing (NextAuth's documented way to invalidate a JWT session), so this fires
// on every ordinary expiry -- the Bar till's 4h/24h policy, and the 90-day
// absolute ceiling for everyone else -- not just on a genuine problem. Suppress
// only those two expected messages; anything else still logs normally.
const EXPECTED_SESSION_ERRORS = new Set(['Session expired', 'Invalid session token']);

/**
 * NextAuth configuration object
 * Defines authentication providers, session strategy, and security settings
 * Session expires after 30 days of inactivity OR 90 days absolute (whichever comes first)
 */
export const authOptions: NextAuthOptions = {
  // Authentication providers configuration
  providers: [
    // Credentials provider: username/email + password authentication
    CredentialsProvider({
      name: 'Credentials',

      // Login form field definitions
      credentials: {
        identifier: { label: 'Username or Email', type: 'text' },
        password: { label: 'Password', type: 'password' },
        // Only ever sent by the bar till's own PIN login (BarPinLogin, app/bar/page.tsx)
        // — checked below only when the authenticated account's role is 'Bar'.
        deviceId: { label: 'Device ID', type: 'text' },
      },

      /**
       * Authorize function: validates credentials and returns user object
       * Called when user submits login form
       * @param credentials User-submitted login data
       * @returns User object if authentication successful, null otherwise
       * @throws Error with message to display to user if authentication fails
       */
      async authorize(credentials, req) {
        // Clear column map cache at start of login to ensure fresh column positions
        // This ensures any Google Sheets column changes are picked up immediately
        clearColumnMapCache();

        // Validate that both fields were provided
        if (!credentials) {
          throw new Error('Please enter your username and password');
        }

        if (!credentials.identifier) {
          throw new Error('Please enter your username and password');
        }

        if (!credentials.password) {
          throw new Error('Please enter your username and password');
        }

        // Extract IP address and user agent from request
        const ipAddress = req?.headers?.['x-forwarded-for'] as string ||
                         req?.headers?.['x-real-ip'] as string ||
                         req?.body?.headers?.['x-forwarded-for'] ||
                         '';
        const userAgent = req?.headers?.['user-agent'] as string ||
                         req?.body?.headers?.['user-agent'] ||
                         '';

        // Authenticate against Postgres (auth-supabase.ts)
        const result = await authenticateUser(
          credentials.identifier,
          credentials.password,
          ipAddress,
          userAgent
        );

        // Check if member authentication succeeded
        if (result.success && result.user) {
          // Bar till: the password alone isn't enough — the physical device also has
          // to be on the admin-approved allowlist (see /admin/bar-devices). Checked
          // here, only for this role, rather than widening it to every login.
          if (hasRole(result.user.role, 'Bar')) {
            const deviceId = credentials.deviceId;
            if (!deviceId || !(await isDeviceTrusted(deviceId))) {
              throw new Error('This device has not been approved. Ask an admin to approve it on Bar Till Devices.');
            }
          }
          return result.user;
        }

        throw new Error(result.error || 'Invalid username or password');
      },
    }),
  ],
  
  // NextAuth callbacks for customizing JWT and session behavior
  callbacks: {
    /**
     * JWT callback: runs when JWT token is created or updated
     * Adds custom user fields to the token for later retrieval
     * Called on every request to validate and refresh the token
     * Also handles impersonation state changes via trigger='update'
     * @param token The existing JWT token
     * @param user The user object (only present on initial sign-in)
     * @param trigger Reason for callback (signin, update, etc.)
     * @param session Session data passed during update() calls
     * @returns Updated token with custom fields
     */
    async jwt({ token, user, trigger, session }) {
      // Check if this is initial sign-in (user object is only present then)
      if (user) {
        // Add custom user fields to JWT token
        // These will be available in the session callback
        token.userName = user.userName;
        token.role = user.role;
        token.roles = parseRoles(user.role);
        token.name = user.name;
        token.email = user.email;
        token.mustChangePassword = user.mustChangePassword ?? false;

        // Store login time for absolute expiration check
        // Used to enforce 90-day maximum session duration
        token.loginTime = Date.now();
        // Bar till (role 'Bar'): tracks idle time separately from loginTime — see the
        // refresh block below and the 4h/24h check in session().
        if (hasRole(user.role, 'Bar')) token.barLastActivityAt = Date.now();

        // Initialize impersonation fields (not impersonating at login)
        token.isImpersonating = false;
        token.originalAdmin = undefined;
        token.impersonationStartTime = undefined;
        token.impersonationSessionId = undefined;
      }

      // Handle session updates triggered via useSession().update().
      // Never trust role, email, name, or targetUser fields from the client payload —
      // always re-verify authorization and load authoritative data from Postgres.
      if (trigger === 'update' && session) {
        // Refresh user data from database (for role changes, etc.)
        if (session.action === 'REFRESH_USER_DATA') {
          if (!token.isImpersonating && typeof token.userName === 'string' && token.userName) {
            const freshUser = await getUserByUsername(token.userName, true);
            if (freshUser) {
              token.role = freshUser.role;
              token.roles = parseRoles(freshUser.role);
              token.name = freshUser.fullName;
              token.email = freshUser.emailAddress || '';
              token.mustChangePassword = freshUser.isTempPassword;
            }
          }
        }

        // Start impersonation
        if (session.action === 'START_IMPERSONATION') {
          const requestedTarget =
            typeof session.targetUser?.userName === 'string'
              ? session.targetUser.userName
              : typeof session.targetUserName === 'string'
                ? session.targetUserName
                : '';

          if (!token.isImpersonating && typeof token.userName === 'string' && token.userName && requestedTarget) {
            const allowed = await canImpersonate(
              token.userName,
              (token.role as string) ?? '',
              requestedTarget
            );
            if (allowed) {
              const targetUser = await getUserByUsername(requestedTarget, true);
              if (targetUser) {
                // Store original admin info before switching
                token.originalAdmin = {
                  userName: token.userName,
                  email: (token.email as string) ?? '',
                  name: (token.name as string) ?? '',
                  role: (token.role as string) ?? '',
                  roles: (token.roles as string[]) ?? parseRoles(token.role as string),
                };

                // Switch to impersonated user using authoritative DB record
                token.userName = targetUser.userName;
                token.email = targetUser.emailAddress || '';
                token.name = targetUser.fullName;
                token.role = targetUser.role;
                token.roles = parseRoles(targetUser.role);
                token.mustChangePassword = targetUser.isTempPassword;
                token.isImpersonating = true;
                token.impersonationStartTime = Date.now();
                token.impersonationSessionId = typeof session.sessionId === 'string' ? session.sessionId : undefined;
              }
            }
          }
        }

        // Stop impersonation
        if (session.action === 'STOP_IMPERSONATION') {
          if (token.isImpersonating && token.originalAdmin) {
            token.userName = token.originalAdmin.userName;
            token.email = token.originalAdmin.email;
            token.name = token.originalAdmin.name;
            token.role = token.originalAdmin.role;
            token.roles = parseRoles(token.originalAdmin.role);

            // Clear impersonation fields
            token.isImpersonating = false;
            token.originalAdmin = undefined;
            token.impersonationStartTime = undefined;
            token.impersonationSessionId = undefined;
            token.mustChangePassword = false; // admins never have temp passwords
          }
        }
      }

      // Bar till idle tracking (not on initial sign-in — barLastActivityAt is already
      // fresh there). Compares against the PREVIOUS value before refreshing it, so
      // session() — which runs right after this, in the same request cycle — can
      // still see whether this request arrived after the idle window had elapsed.
      // Refreshing first would make the idle check always pass, since it would be
      // comparing "now" against a timestamp of "now".
      if (!user && hasRole(token.role as string, 'Bar')) {
        const fourHoursInMs = 4 * 60 * 60 * 1000;
        const previous = token.barLastActivityAt as number | undefined;
        token.barIdleExpired = !!previous && Date.now() - previous > fourHoursInMs;
        token.barLastActivityAt = Date.now();
      }

      return token;
    },

    /**
     * Session callback: runs on every request to check/update session
     * Enforces absolute 90-day session expiration (regardless of activity)
     * Adds custom user fields from JWT token to session object
     * @param session The session object sent to client
     * @param token The JWT token containing user data
     * @returns Updated session with custom fields
     * @throws Error if session is invalid or has exceeded 90-day absolute limit
     */
    async session({ session, token }) {
      // If token is missing required fields, it's invalid (e.g., decryption failed)
      // Throw error to invalidate the session. Role can legitimately be empty (= regular member).
      if (!token.userName) {
        throw new Error('Invalid session token');
      }

      const loginTime = token.loginTime as number;

      // Invalidate kiosk sessions created before 2026-05-18 (unauthorised access via removed guest link)
      if (token.userName === 'clubhouse' && loginTime && loginTime < 1779062400000) {
        throw new Error('Session expired');
      }

      if (hasRole(token.role as string, 'Bar')) {
        // Bar till: much tighter than the general policy below — a lost/stolen
        // tablet's session self-expires fast. 24h absolute regardless of activity,
        // or 4h since the last request (see the jwt() callback for how
        // barIdleExpired is computed against the pre-refresh timestamp).
        const twentyFourHoursInMs = 24 * 60 * 60 * 1000;
        if (loginTime && Date.now() - loginTime > twentyFourHoursInMs) {
          throw new Error('Session expired');
        }
        if (token.barIdleExpired) {
          throw new Error('Session expired');
        }
      } else {
        // Check if session has exceeded absolute expiration (90 days)
        const threeMonthsInMs = 90 * 24 * 60 * 60 * 1000; // 90 days in milliseconds
        if (loginTime) {
          const timeSinceLogin = Date.now() - loginTime;
          if (timeSinceLogin > threeMonthsInMs) {
            // Session has exceeded 3 months - force logout
            // This prevents indefinite sessions even with continued activity
            throw new Error('Session expired');
          }
        }
      }

      // Add custom fields from JWT token to session object
      // Session object is what client-side code can access
      if (session.user) {
        session.user.userName = token.userName as string;
        session.user.role = (token.role as string) ?? '';
        session.user.roles = (token.roles as string[]) ?? parseRoles(token.role as string);
        session.user.name = token.name as string;
        session.user.email = token.email as string;
        session.user.mustChangePassword = (token.mustChangePassword as boolean | undefined) ?? false;

        // Add impersonation fields to session
        session.user.isImpersonating = token.isImpersonating || false;
        if (token.originalAdmin) {
          session.user.originalAdmin = token.originalAdmin;
        }
      }

      return session;
    },
  },
  
  // Custom page URLs for authentication flows
  pages: {
    signIn: '/login',  // Redirect to /login for sign-in
    error: '/login',   // Redirect errors to /login page (shows error message)
  },

  // Session configuration
  session: {
    strategy: 'jwt',  // Use JWT tokens (stored client-side) instead of database sessions
    maxAge: 45 * 24 * 60 * 60,  // Session cookie expires after 45 days of inactivity; 90-day absolute ceiling enforced above
    // Default (24h) is too coarse for the Bar till's 4h idle check above: NextAuth only
    // re-issues the JWT cookie at most once per updateAge even under continuous use, so
    // without this, barLastActivityAt read back on a later request could be up to a day
    // stale — session() would then see "idle" during genuinely continuous use. 5 minutes
    // is granular enough for a 4h window and has no visible effect on any other role.
    updateAge: 5 * 60,
  },

  // Secret key for signing JWT tokens (MUST be set in environment variables)
  secret: process.env.NEXTAUTH_SECRET,

  // Only overrides error() -- NextAuth merges this with its defaults, so warn()
  // and debug() are untouched. See EXPECTED_SESSION_ERRORS above.
  logger: {
    error(code, metadata) {
      const message = metadata instanceof Error ? metadata.message : undefined;
      if (code === 'JWT_SESSION_ERROR' && message && EXPECTED_SESSION_ERRORS.has(message)) {
        return;
      }
      console.error(`[next-auth][error][${code}]`, metadata);
    },
  },
};
