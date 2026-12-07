# TurnTrack

Turnover cleaning tracker for short-term rental hosts and cleaning businesses: [turntrack.io](https://turntrack.io).

Stack: Rails 8, Tailwind CSS 4, Postgres, Hotwire, Solid Queue. Deployed on Render.

## Accounts and roles

Every user belongs to one organization.

| Organization | Roles |
| --- | --- |
| Host | owner (manager later) |
| Cleaning business | owner, cleaner (a business can have many cleaners) |

Authorization uses Pundit policies in `app/policies`.

## Local setup

```sh
bundle install
bin/rails db:prepare db:seed   # demo logins: host@turntrack.test, owner@turntrack.test, cleaner@turntrack.test / password123
bin/dev                        # Rails + Tailwind watcher on http://localhost:3000
bin/rails test
```

## Deploying on Render

`render.yaml` is a Render Blueprint: one web service ($7/month plan) and one Postgres database ($6/month plan).

1. In Render, choose **New → Blueprint** and pick this repository.
2. Render generates `SECRET_KEY_BASE` itself, so no master key is needed. The app keeps no encrypted credentials yet; when it needs secrets (mail provider keys), add them as Render environment variables.
3. After the first deploy, point DNS for `turntrack.io` and `www.turntrack.io` at Render as shown on the service's Custom Domains page.

The Blueprint also generates the three Active Record encryption keys (`AR_ENCRYPTION_*`), which protect iCal links and access notes. Never change them after the first deploy, or saved calendar links can no longer be read.

## Calendar sync

`SyncAllCalendarFeedsJob` runs every 30 minutes (`config/recurring.yml`) and queues `SyncCalendarFeedJob` for each feed. `CalendarSync` fetches and parses the iCal feed into bookings; `TurnoverReconciler` turns each reserved checkout into a turnover, flags same-day turnovers, moves turnovers whose dates changed, and cancels (never deletes) ones whose booking disappeared. Hosts can also press **Sync now** on a property.

Solid Queue runs inside Puma (`SOLID_QUEUE_IN_PUMA`), and the Solid Queue, Cache and Cable tables live in the main database, so production needs only the one Postgres instance.
