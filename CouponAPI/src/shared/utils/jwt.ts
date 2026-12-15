import jwt from 'jsonwebtoken';
import crypto from 'crypto';
import { env } from '../../config/env';
import { UserRole } from '../types/roles';
import { UnauthorizedError } from './AppError';

export interface JwtPayload {
  userId: string;
  role: UserRole;
  phone?: string;
  email?: string;
}

/**
 * Signs a short-lived access token (24h).
 */
export const signAccessToken = (payload: JwtPayload): string =>
  jwt.sign(payload, env.JWT_SECRET, { expiresIn: env.JWT_EXPIRES_IN as jwt.SignOptions['expiresIn'] });

/**
 * Signs a long-lived refresh token (7d).
 */
export const signRefreshToken = (payload: JwtPayload): string =>
  jwt.sign(payload, env.JWT_REFRESH_SECRET, { expiresIn: env.JWT_REFRESH_EXPIRES_IN as jwt.SignOptions['expiresIn'] });

/**
 * Verifies an access token and returns the decoded payload.
 * Throws if invalid or expired.
 */
export const verifyAccessToken = (token: string): JwtPayload =>
  jwt.verify(token, env.JWT_SECRET) as JwtPayload;

/**
 * Verifies a refresh token and returns the decoded payload.
 * Throws if invalid or expired.
 */
export const verifyRefreshToken = (token: string): JwtPayload =>
  jwt.verify(token, env.JWT_REFRESH_SECRET) as JwtPayload;

/**
 * Signs a short-lived registration token (30 mins) for sellers who verified OTP but haven't registered.
 */
export const signRegistrationToken = (phone: string): string =>
  jwt.sign({ phone, role: 'registration_only' }, env.JWT_SECRET, { expiresIn: '30m' });

/**
 * Verifies a registration token. Throws if invalid, expired, or wrong role.
 */
export const verifyRegistrationToken = (token: string): { phone: string } => {
  let payload: any;
  try {
    payload = jwt.verify(token, env.JWT_SECRET);
  } catch {
    throw UnauthorizedError('Registration token is invalid or expired');
  }
  if (payload.role !== 'registration_only' || !payload.phone) {
    throw UnauthorizedError('Invalid registration token');
  }
  return { phone: payload.phone };
};