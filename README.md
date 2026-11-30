# Travel Buddy

A shared place for one trip: who is going, when, the day-by-day plan, the tickets and papers, who paid for what, and what each person still has to pack.

Group chats lose this. The dates sit in one message, the hotel PDF in another, and the argument about the taxi in a third. Travel Buddy keeps that record with the people on the trip, so anyone who was invited can open the same trip and see the current plan.

A trip is a title, one destination, and a pair of dates, plus the people on it. That is enough for a weekend away and for a shorter journey. The website is laid out like a boarding pass on purpose: departure, return, travellers, then the sections underneath.

## One repo, two clients

This repository is a monorepo. The website and the phone app are two clients of one backend.

The backend is the Next.js app in `apps/web`. It owns the pages, the server actions, and the JSON API. Both clients sign in through Neon Auth, read the same Postgres database, and use the same private `assets` bucket. There is no second server for the phone.

| Client | Where it lives | How it reaches the data |
| --- | --- | --- |
| Website | `apps/web` | Server components and server actions, in the same app as the backend |
| Android and iOS | `apps/mobile` | Flutter screens. Sign-in goes to `/api/auth`. Trips go to `/api/v1`. File upload and download use the same routes as the website. |

The phone draws its own screens. It does not load the website in a browser view, and it cannot call server actions. It is a Dart project, so `pnpm install` does not install it. How to run it is in `apps/mobile/README.md`.

## What a trip holds

| Section | What it is for |
| --- | --- |
| Itinerary | One stop at a time, on a day of the trip. Days fold shut. A stop with no named people is for everyone, including people invited later. |
| Tickets | Files the group needs at the gate or the hotel. The display name can be changed. The stored file stays put. |
| Documents | Two piles. **Personal** papers belong to one account and follow that person across trips. **This trip** (called **Group** when more than one person is on the trip) is shared with everyone invited. |
| Expenses | What was paid, who paid it, and how it is split: equally, by exact amounts, by percent, or by shares. Payments between people are recorded separately from the cost of an item. |
| Checklist | Shared lists and a private list. Each person ticks their own items. |
| Luggage | A private packing list. Other people on the trip cannot read your bags. |
| Cover photo | One photo on the trip. A shared photo album is not built yet. The Photos tab says so. |

A trip with one person drops the group wording. There is no "everyone" when you are the only traveller.

## How access works

Membership is the check. If you are not on the trip, you do not see it, and you do not get its files.

Accounts come from the auth service configured by `NEON_AUTH_BASE_URL`. Today that service is Neon Auth. The website talks to it only through `apps/web/lib/auth`. User ids are stored as text on our own tables. A person's name and email are copied onto `profile` when they sign in, and every later query reads `profile`. There is no foreign key into the auth provider's tables.

Files go through `apps/web/lib/storage.ts`. The bucket is private S3-compatible storage. The current adapter is Neon's, because that is the bucket in use. The keys are the ordinary `AWS_*` variables. Swapping the provider means changing that one file and those variables.

Some things are private even inside a trip:

- Luggage belongs to one traveller.
- Personal documents belong to one account, not to a trip.
- A personal checklist is visible only to its owner.
- Profile photos and trip covers are served by the app after it checks who is asking.

Shared files (tickets and trip documents) live in a private object-storage bucket named `assets`. The browser never receives a storage credential. The app checks membership, then streams the file.

## Stack

- [pnpm](https://pnpm.io) workspaces and [Turborepo](https://turbo.build) for the JavaScript packages
- [Next.js](https://nextjs.org) App Router, React, and Tailwind CSS for the website and the API
- [Flutter](https://flutter.dev) for the Android and iOS app
- [Drizzle](https://orm.drizzle.team) and Postgres. The current database is Neon.
- Sign-in through the auth URL in `NEON_AUTH_BASE_URL`. The current provider is Neon Auth.
- Private files through an S3-compatible API. The current bucket is Neon object storage.

The website and the API are deployed together on Vercel. Server functions run in Singapore (`sin1`) because the database, auth, and files are in `ap-southeast-1`. Leaving the functions in another region makes every page wait on that round trip. The phone app calls that deployed site.

## Repository

```
apps/web              Backend and website: pages, server actions, /api/v1, and file routes
apps/mobile           Flutter app for Android and iOS
packages/db           Drizzle schema, SQL migrations, and queries
packages/validators   Shared validation for forms and splits
neon.ts               Neon Auth and the private assets bucket
```

`packages/db` and `packages/validators` are JavaScript packages in the pnpm workspace. The website calls functions from `@travel-buddy/db` and does not import `drizzle-orm` itself. Validation shared by a form and the server lives in `@travel-buddy/validators`. The Flutter app does not import those packages. Its rules stay on the server, behind `/api/v1`.

Server actions return `{ error?: string }` when something the person did should be shown on the form. Dates travel as `YYYY-MM-DD` strings from SQL, and the UI prints them as `6 Nov 2026`.

## Requirements

- Node.js 20 or newer
- pnpm 12.16.1, pinned in `package.json` under `packageManager`
- A Neon project with Auth turned on and a private bucket named `assets`

## Local development

Clone the repository and install from the root.

```bash
git clone https://github.com/Pallabch/TravelBuddy.git
cd TravelBuddy
pnpm install
```

`pnpm install` links `apps/web/.env.local` to the root `.env.local` once that file exists. If you create `.env.local` afterwards, run `pnpm install` again so the web app can see it.

Create the environment file and fill it in. Do not commit it.

```bash
cp .env.example .env.local
```

| Variable | What it is |
| --- | --- |
| `DATABASE_URL` | Pooled Neon connection string. The host name contains `-pooler`. The running app uses this. |
| `DATABASE_URL_UNPOOLED` | Direct Neon connection string, without `-pooler`. Migrations use this. |
| `NEON_AUTH_BASE_URL` | Neon Auth base URL for this project. |
| `NEON_AUTH_JWKS_URL` | Neon Auth JWKS URL for this project. |
| `NEON_AUTH_COOKIE_SECRET` | A secret you create, at least 32 characters. Neon does not issue this. `openssl rand -base64 32` is enough. |
| `AWS_ACCESS_KEY_ID` | Key for the private `assets` bucket. |
| `AWS_SECRET_ACCESS_KEY` | Secret for that bucket. |
| `AWS_ENDPOINT_URL_S3` | Neon object-storage endpoint. |
| `AWS_REGION` | Region of that endpoint. This project uses `ap-southeast-1`. |

If this folder is already linked to the Neon project, `neon deploy` applies `neon.ts` (Auth and the `assets` bucket) and writes the Neon-issued values into `.env.local`. You still set `NEON_AUTH_COOKIE_SECRET` yourself.

Apply the migrations. This command reads `DATABASE_URL_UNPOOLED`.

```bash
pnpm --filter @travel-buddy/db db:migrate
```

Start the site.

```bash
pnpm dev
```

Open http://localhost:3000. Create an account on the landing page, then open **Trips**.

The phone app is optional for this loop. With Flutter installed, run it from `apps/mobile` and set **Server** to this machine while `pnpm dev` is running. See `apps/mobile/README.md`.

## Checks

Ping the database:

```bash
pnpm db:ping
```

Typecheck the web app:

```bash
pnpm --filter @travel-buddy/web exec tsc --noEmit
```

Build for production:

```bash
pnpm build
```

## Contributing

Issues and pull requests are welcome.

- Keep a change inside the package that owns it. A new column is a Drizzle table in `packages/db` plus a SQL migration, applied with the unpooled URL. A form rule goes in `packages/validators` when both the page and the server need it.
- A behavior both clients already show belongs in the same change, on the website and in `apps/mobile`. If the phone is left behind, say so in the pull request. New phone behavior goes through `/api/v1` and the existing database functions.
- Preserve the privacy split. A feature that is personal must not become readable by the rest of the trip, and a one-person trip should not grow group copy.
- Do not commit `.env.local`, credentials, or session tokens.

## License

No license has been chosen yet. Until one is added, the copyright stays with the maintainer and reuse needs their permission.
