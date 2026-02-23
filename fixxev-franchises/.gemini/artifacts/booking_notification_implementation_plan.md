---
description: Complete Booking & Notification System Implementation
---

# Booking & Notification System - Implementation Plan

## Overview
Build a complete booking system with multi-step checkout, real-time notifications across all platforms (User app, Franchise app, Admin app), and comprehensive booking management.

## Phase 1: Backend - Database Models & API

### 1.1 Create Booking Model
**File**: `backend/models/Booking.js`
- bookingId (auto-generated)
- userId (ref to User)
- franchiseId (ref to Franchise)
- services[] (array of selected services with details)
- appointmentDate
- timeSlot
- totalAmount
- status (pending, confirmed, in-progress, completed, cancelled)
- userDetails (name, phone, email)
- franchiseDetails (name, address, phone)
- vehicleDetails (if applicable)
- addressId (ref to user's saved address)
- paymentStatus
- createdAt, updatedAt

### 1.2 Create Notification Model
**File**: `backend/models/Notification.js`
- recipientType (user, franchise, admin)
- recipientId
- title
- message
- type (booking_created, booking_confirmed, booking_updated, etc.)
- relatedBookingId
- isRead (boolean)
- createdAt

### 1.3 Setup Socket.IO
**File**: `backend/server.js`
- Install socket.io
- Configure socket.io server
- Create socket event handlers for real-time notifications

### 1.4 Create Booking Routes
**File**: `backend/routes/bookings.js`
- POST /api/bookings - Create new booking
- GET /api/bookings/user/:userId - Get user bookings
- GET /api/bookings/franchise/:franchiseId - Get franchise bookings
- GET /api/bookings - Get all bookings (admin)
- PUT /api/bookings/:id - Update booking status
- DELETE /api/bookings/:id - Cancel booking

### 1.5 Create Notification Routes
**File**: `backend/routes/notifications.js`
- GET /api/notifications/:recipientType/:recipientId - Get notifications
- PUT /api/notifications/:id/read - Mark as read
- POST /api/notifications - Create notification (internal)

## Phase 2: User App - Booking Flow

### 2.1 Services Selection Screen
**File**: `lib/appscreens/booking/services_selection_screen.dart`
- Display available services
- Multi-select services
- Show service details, prices
- Continue to date/time selection

### 2.2 Date & Time Selection Screen
**File**: `lib/appscreens/booking/datetime_selection_screen.dart`
- Month calendar widget
- Available time slots
- Validation for past dates
- Continue to checkout

### 2.3 Checkout Summary Screen
**File**: `lib/appscreens/booking/checkout_screen.dart`
- Display selected services summary
- Show date, time
- Address selection
- Total amount
- Confirm booking button

### 2.4 User Bookings Screen
**File**: `lib/appscreens/bookings/bookings_screen.dart`
- List all user bookings
- Filter by status (upcoming, completed, cancelled)
- Booking detail view
- Cancel booking option

### 2.5 User Notifications Screen
**File**: `lib/appscreens/notifications/notifications_screen.dart`
- List all notifications
- Mark as read functionality
- Navigate to related booking
- Real-time updates via Socket.IO

## Phase 3: Franchise App - Booking Management

### 3.1 Franchise Bookings Screen
**File**: `franchise_app/lib/screens/bookings/franchise_bookings_screen.dart`
- List all franchise bookings
- Filter by status
- Update booking status
- View booking details

### 3.2 Franchise Notifications
**File**: `franchise_app/lib/screens/notifications/notifications_screen.dart`
- Notification list
- Real-time notifications
- Badge count in header

## Phase 4: Admin App - Full Overview

### 4.1 Admin Bookings Screen
**File**: `admin_app/lib/screens/bookings_screen.dart`
- View all bookings across system
- Advanced filters
- Analytics/stats
- Export functionality

### 4.2 Admin Notifications
**File**: `admin_app/lib/screens/notifications_screen.dart`
- System-wide notifications
- Manage notification templates

## Phase 5: Socket.IO Integration

### 5.1 Client Setup (All Apps)
- Add socket_io_client package
- Create SocketService class
- Connect to backend Socket.IO server
- Listen for notification events

### 5.2 Web Push Notifications
- Setup service worker for web
- Request notification permissions
- Display browser notifications

## Implementation Order

1. **Start**: Backend models and API routes
2. **Core**: Socket.IO setup
3. **User Flow**: Booking checkout screens
4. **Management**: Franchise & Admin screens
5. **Polish**: Real-time notifications & push

## Dependencies Needed

### Backend
- socket.io
- mongoose (already installed)

### Flutter Apps
- socket_io_client
- table_calendar (for date picker)
- flutter_local_notifications (for push)
- badges (for notification badges)

## Next Steps
1. Create backend models
2. Setup Socket.IO
3. Create booking API routes
4. Build user booking flow
5. Implement notification system
6. Add real-time updates

---
**Status**: Ready to implement
**Estimated Time**: 3-4 hours for complete implementation
