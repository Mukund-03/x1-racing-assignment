# Library Management System

A simple library management system built as part of the X1 Racing Group Full Stack Development Internship assignment.

The project uses Supabase as its backend and a standalone HTML, CSS, and JavaScript frontend. It supports viewing the book catalogue, searching for books, and displaying the three most borrowed books.

## Features

- **Book Catalogue:** Fetches and displays books stored in the Supabase database.
- **Book Search:** Allows users to search the catalogue.
- **Popular Books:** Displays the top three most borrowed books using a Supabase Edge Function.
- **Reservations:** Database support for book reservations, including reservation status tracking and duplicate reservation prevention.
- **Row Level Security:** Uses Supabase RLS policies to control access to database records.

## Tech Stack

| Technology | Purpose |
|---|---|
| PostgreSQL | Database |
| Supabase | Database hosting, REST API, and Edge Functions |
| Deno / TypeScript | Edge Function |
| HTML | Frontend structure |
| CSS | Frontend styling |
| JavaScript | Frontend logic |
| Postman | API testing |

## Project Structure

```text
.
├── database/
│   ├── migration_broken.sql
│   ├── migration.sql
│   └── migration_002.sql
│
├── supabase/
│   └── functions/
│       └── popular-books/
│           └── index.ts
│
├── frontend/
│   └── index.html
│
├── screenshots/
│
├── NOTES.md
└── README.md
```

## Database Setup

The database is hosted on Supabase.

The SQL files are organised as follows:

- `migration_broken.sql` – Original migration provided with the assignment.
- `migration.sql` – Corrected version of the original migration.
- `migration_002.sql` – Additional migration for the reservations feature.

To recreate the database in a new Supabase project:

1. Create a Supabase project.
2. Open the SQL Editor.
3. Execute `migration.sql`.
4. Execute `migration_002.sql`.

The migrations include their respective verification blocks.

**Note:** Do not execute these migrations again on an already configured project, as the tables and other database objects already exist.

## Edge Function – Popular Books

Function name: `popular-books`

The function calculates the borrow count for each book using loan records and returns the top three books.

**Endpoint:**

```text
https://sunicktzyqxqpacdokfc.supabase.co/functions/v1/popular-books
```

### Request Configuration

The Edge Function can be tested using Postman or a browser-based HTTP client.

- **Method:** GET
- **URL:** The deployed `popular-books` function URL.
- **Headers:**

| Header | Value |
|---|---|
| `apikey` | Supabase publishable key |
| `Accept` | `application/json` |

No request body is required.

The publishable key is used to identify the Supabase project. The function uses its server-side environment configuration to access the database. The service role key is never exposed in the frontend.

**Example response:**

```json
{
  "success": true,
  "data": [
    {
      "title": "The Guide",
      "author": "R K Narayan",
      "borrow_count": 3
    },
    {
      "title": "The White Tiger",
      "author": "Aravind Adiga",
      "borrow_count": 2
    }
    {
      "title": "Train to Pakistan",
      "author": "Khushwant Singh",
      "borrow_count": 2
    }
  ]
}
```

The actual response contains up to three books.

The function was deployed to Supabase and tested using Postman.

## Running the Frontend

The frontend does not require Node.js, npm, a build process, or a development server.

1. Open the `frontend` folder.
2. Open `index.html` in a text editor.
3. Configure the Supabase project URL and publishable key in the JavaScript configuration section.
4. Save the file.
5. Double-click `index.html` to open it in a browser.

The frontend fetches catalogue data directly from the Supabase REST API and popular-book data from the deployed Edge Function.

## Screenshots

The `screenshots/` directory contains evidence of:

- Database migration verification.
- Reservation constraints, indexes, and RLS policies.
- Successful Edge Function response in Postman.
- Frontend catalogue and popular-books display.
- Browser Developer Tools responses for both API requests.

## Additional Documentation

Refer to [NOTES.md](NOTES.md) for implementation decisions, debugging steps, database design explanations, testing details, and known limitations.