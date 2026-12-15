import { Router } from 'express';
import type { Request, Response, NextFunction } from 'express';
import { InfluencersController } from './influencers.controller';
import { validate } from '../../shared/middlewares/validate';
import { authenticate } from '../../shared/middlewares/auth';
import { requireSubscription } from '../../shared/middlewares/subscription';
import {
  registerInfluencerSchema,
  updateInfluencerSchema,
  presignMediaSchema,
  confirmMediaSchema,
  findInfluencersSchema,
  createServiceSchema,
  updateServiceSchema,
  createBookingSchema,
  updateBookingStatusSchema,
} from './influencers.validator';

import './influencers.swagger';

const router = Router();
const controller = new InfluencersController();

// ─── Public / Initial Setup ───────────────────────────────────────────────────
router.post(
  '/register',
  validate(registerInfluencerSchema),
  controller.register
);

router.get(
  '/niches',
  controller.getActiveNiches
);

// ─── Influencer Protected Routes ──────────────────────────────────────────────
// Mounted BEFORE the customer routes so that `/me` is not swallowed by the
// `/:id` public-profile route (which also requires a user subscription).
const influencerRouter = Router();

/**
 * Authenticates the caller and only continues when the token belongs to an
 * influencer. Anyone else falls through (`next('router')`) to the customer
 * routes below, so `/me/bookings` keeps working for regular users.
 */
const onlyInfluencers = (
  req: Request,
  _res: Response,
  next: NextFunction,
): void => {
  if (req.user?.role !== 'influencer') return next('router');
  next();
};

influencerRouter.use(authenticate, onlyInfluencers);

influencerRouter.get('/me', controller.getProfile);
influencerRouter.patch('/me', validate(updateInfluencerSchema), controller.updateProfile);
influencerRouter.post('/me/photo/presign', validate(presignMediaSchema), controller.presignProfilePhoto);
influencerRouter.post('/me/photo/confirm', validate(confirmMediaSchema), controller.confirmProfilePhoto);
influencerRouter.get('/me/dashboard', controller.getDashboard);

// Services Management
influencerRouter.get('/me/services', controller.getMyServices);
influencerRouter.post('/me/services', validate(createServiceSchema), controller.addService);
influencerRouter.patch('/me/services/:id', validate(updateServiceSchema), controller.updateService);
influencerRouter.post('/me/services/:id/toggle-status', controller.toggleServiceStatus);
influencerRouter.delete('/me/services/:id', controller.deleteService);

// Bookings Management
influencerRouter.get('/me/bookings', controller.getMyIncomingBookings);
influencerRouter.patch('/me/bookings/:id', validate(updateBookingStatusSchema), controller.updateBookingStatus);

router.use(influencerRouter);

// ─── Customer Routes (Authenticated Users) ────────────────────────────────────
const customerRouter = Router();
customerRouter.use(authenticate);

customerRouter.get(
  '/',
  validate(findInfluencersSchema, 'query'),
  controller.findInfluencers
);

customerRouter.get(
  '/me/bookings',
  controller.getUserBookings
);

customerRouter.get(
  '/:id',
  requireSubscription,
  controller.getPublicProfile
);

customerRouter.post(
  '/book',
  requireSubscription,
  validate(createBookingSchema),
  controller.createBooking
);

router.use(customerRouter);

export { router as influencersRouter };
