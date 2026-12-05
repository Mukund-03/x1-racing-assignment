# X1 Racing Group – Assignment Submission

## 1. Supabase Project Details

- **Project URL:** https://sunicktzyqxqpacdokfc.supabase.co
- **Publishable Key:** sb_publishable_sj01hMdgzw6GMhCUEnLlxA_r1a_TyQH

The publishable key is provided for accessing the Supabase project through the frontend. Database access is controlled through Row Level Security policies.

## 2. Database Migrations

The following SQL files are included in the `database/` directory:

- `migration.sql` – Corrected original database migration.
- `migration_002.sql` – Reservations feature migration.

## 3. Supabase Edge Function

- **Function Name:** popular-books
- **HTTP Method:** GET
- **Live Function URL:**

https://sunicktzyqxqpacdokfc.supabase.co/functions/v1/popular-books

The function returns the three most borrowed books, including their titles, authors, and borrow counts.

## 4. Frontend

The standalone frontend is available at:

`frontend/index.html`

It can be opened directly in a browser without requiring a development server or build process.

## 5. Screenshots

The `screenshots/` directory contains:

- SQL migration verification results.
- Reservations migration verification.
- Successful Edge Function response from Postman.
- Frontend displaying live catalogue and popular-book data.
- Browser Developer Tools responses for both API requests.

## 6. Implementation Notes

Refer to `NOTES.md` for the implementation approach, database design decisions, debugging process, testing, and known limitations.

## 7. Repository

**GitHub:** https://github.com/Mukund-03/x1-racing-assignment.git