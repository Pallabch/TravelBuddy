# Agents

Travel Buddy is two clients. Read this before changing either one.

- `apps/web` is the Next.js website. Trip editing goes through server actions.
- `apps/mobile` is the Flutter app for Android and iOS. It has its own screens and cannot call server actions.

The phone covers Plan, Documents, Money, Photos, Checklist, Luggage, and People, plus sign-in, creating a trip, search, and profile. If you change a behavior the other client already has, update that client in the same change or say what it still lacks.

New phone behavior belongs in `apps/web/app/api/v1` and must call the existing database functions. File upload and download stay on `/api/trips` and `/api/profile`. The phone reuses the website session from `/api/auth`.

`/api/mcp` is an MCP server for other agents. It calls the same database functions. A traveler creates the token on their profile.

`apps/mobile/lib/preview_main.dart` is a sample viewer, not the product.
