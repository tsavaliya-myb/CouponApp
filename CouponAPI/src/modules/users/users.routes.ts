import { Router } from 'express';
import { UsersController } from './users.controller';
import { validate } from '../../shared/middlewares/validate';
import { authenticate } from '../../shared/middlewares/auth';
import { registerUserSchema, updateUserSchema, pushSubscriptionSchema } from './users.validator';

import './users.swagger';

const router = Router();
const controller = new UsersController();

// ─── Public Routes ────────────────────────────────────────────────────────────
router.post(
  '/register',
  validate(registerUserSchema),
  controller.register
);

// ─── Protected Routes (Customers) ─────────────────────────────────────────────
router.use(authenticate);

router.get(
  '/me',
  controller.getProfile
);

router.get(
  '/leaderboard',
  controller.getLeaderboard
);

router.get(
  '/me/referrals',
  controller.getReferralStats
);

router.patch(
  '/me',
  validate(updateUserSchema),
  controller.updateProfile
);

// Device registration — stores the OneSignal subscription id for this user
router.patch(
  '/me/push-subscription',
  validate(pushSubscriptionSchema),
  controller.savePushSubscription
);

// ─── App Settings (any logged-in user) ───────────────────────────────────────
router.get(
  '/settings',
  controller.getAppSettings
);

export { router as usersRouter };
