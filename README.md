# TechNova Challenge — Official website

Website of the **TechNova Challenge**, a national tech innovation competition for university students in Benin: edition pages, rules and stages, team registration, live progress, a public archive of past winners, and **paid public voting** for the finalist teams through mobile money.

## Stack

- **React 18 + TypeScript**, Vite, React Router, Framer Motion
- **Supabase** (Postgres, Auth, Storage) for teams, votes, media and the admin dashboard
- **KKiaPay** for mobile-money payments
- **Vercel** for hosting, with a serverless function for the payment webhook (`api/kkiapay-webhook.ts`)

## Paid voting, counted server-side

Each vote is a small payment. To make sure a vote is counted once, and only after the payment is confirmed:

1. The client creates a `pending` row in `vote_transactions` (team, number of votes, amount).
2. The user pays through KKiaPay.
3. KKiaPay calls the **webhook** (`api/kkiapay-webhook.ts`), which confirms the transaction server-side, independently of the user's browser.
4. A single Postgres function, `confirm_vote_transaction`, switches the row from `pending` to `success` and adds the votes to the team **in one atomic update**. If the webhook and the client both try to confirm, only the first call counts, so votes are never counted twice.

Schema and function: [`supabase_vote_webhook.sql`](supabase_vote_webhook.sql).

## Pages

Home, About, Edition 2026, Stages, Process, Rules, Participate (registration), Team 2026, Partners, Gallery, Live progress, Voting and Winners voting, Winners 2025, Archives, Contact, plus a login and an admin dashboard.

## Run locally

```bash
npm install
# create .env.local with your own keys:
#   VITE_SUPABASE_URL, VITE_SUPABASE_ANON_KEY            (front end)
#   SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY, SUPABASE_STORAGE_BUCKET,
#   KKIAPAY_PUBLIC_KEY, KKIAPAY_PRIVATE_KEY, KKIAPAY_SECRET_KEY, KKIAPAY_WEBHOOK_SECRET  (webhook)
npm run dev
```

In production these variables are set in the Vercel project settings, never in the repository.

## Author

**Sid Deguenon**, full stack developer and member of the TechNova Challenge organizing team — [GitHub](https://github.com/DgnSid) · [LinkedIn](https://linkedin.com/in/sid-deguenon368561313)
