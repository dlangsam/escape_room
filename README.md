# Escape Room Booking API

A Rails API for booking escape room time slots with a temporary "hold" mechanism. Teams can reserve a slot for 5 minutes while coordinating with friends, then confirm or release the booking.

## Setup

```bash
ruby --version  # Requires Ruby 3.3+
bin/setup
bin/rails db:seed  # Creates 3 rooms with time slots for the next 7 days
bin/rails server
```

## Running Tests

```bash
bundle exec rspec
```

## API Endpoints

### List available time slots

```
GET /time_slots
GET /time_slots?date=2026-03-14
```

Returns only slots that are available (not currently held or confirmed).

### Hold a slot

```
POST /time_slots/:id/hold
Body: { "email": "player@example.com" }
```

Temporarily reserves the slot for 5 minutes. Returns `409 Conflict` if the slot is already held or booked.

### Confirm a hold

```
POST /time_slots/:id/confirm
Body: { "email": "player@example.com" }
```

Converts a hold into a confirmed booking. The email must match the original hold. Returns `409 Conflict` if the hold has expired or been released.

### Release a hold

```
POST /time_slots/:id/release
Body: { "email": "player@example.com" }
```

Explicitly releases a held slot, making it available again.

### View your bookings

```
GET /bookings?email=player@example.com
```

Returns all active (held/confirmed) bookings for the given email.

## Architecture Decisions

### Hold expiration: lazy evaluation vs. background job

Holds are checked for expiration at query time rather than using a background job. When a slot is accessed, we check if `held_at` is older than 5 minutes and treat it as expired. This avoids the need for additional infrastructure while being correct for all user-facing operations.

**Trade-off:** Expired holds remain in the database until someone interacts with that slot. In production, a periodic background job would be preferable to proactively clean up expired holds — this matters for accurate reporting and keeping the available-slots query efficient at scale. Solid Queue (Rails 8's built-in job backend, which uses the database instead of requiring Redis) is already included in this project and would be a natural fit for this — it avoids the operational overhead of running a separate Redis instance just for background jobs.

### Concurrency control

The `hold` action uses `TimeSlot.lock.find(id)` which acquires a row-level database lock, preventing two concurrent requests from both seeing the slot as available and creating duplicate holds. SQLite serializes writes at the database level, which provides additional protection in this setup. In production with PostgreSQL, the row-level lock would be essential.

### No User model

Authentication is simulated via email address (case-insensitive). In a production API, we'd require authentication (e.g., session-based or token-based), which would create a user record. Bookings would be tied to a `user_id` foreign key rather than an email string. This would also eliminate the need to pass email in the confirm/release request bodies.

### Time slot overlap validation

`TimeSlot` validates that no two slots in the same room overlap. This is enforced at the model level with a database query check on create/update. In a high-throughput production system, a database-level exclusion constraint (PostgreSQL `EXCLUDE USING gist`) would be more robust.

## What I'd add with more time

- **Authentication** — Token-based auth (e.g., Devise + JWT) instead of email-in-body
- **Pagination** — For the time slots and bookings index endpoints
- **Background expiration job** — Proactively expire stale holds via Solid Queue
- **Room capacity** — Support multiple concurrent bookings per slot (e.g., for larger rooms with multiple teams)
- **Database constraints** — Unique index on `bookings(time_slot_id)` where status is `held` or `confirmed`, to enforce at the DB level
- **Hold limits** — Cap the number of active holds per email (e.g., max 3 at a time) and prevent overlapping holds. The 5-minute auto-expiration mitigates this somewhat, but explicit limits would prevent someone from cycling through holds to block availability
- **Rate limiting** — Prevent abuse of the hold endpoint

## AI Tools Used

I used Claude Code as a pair programming partner throughout this project. I drove the architecture and design decisions — the data model, the hold/confirm/release state machine, overlap validation on time slots, lazy expiration strategy, and email-based authorization. Claude helped me move faster by generating boilerplate (Rails scaffolding, migrations, RSpec setup) and translating my design into working code as we iterated together.
