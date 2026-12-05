# Implementation Notes – X1 Racing Group Assignment

## 1. Understanding the Problem and Initial Approach

Before making any changes, I went through the project guide to understand the intended working of the library system and what each part of the assignment was trying to achieve.

I then read through the original broken SQL migration to understand the tables, their relationships, the initial data, and the security policies being created.

Based on this, I developed a rough understanding of the database structure in my mind before starting the implementation.

I created a Supabase project and attempted to run the provided SQL migration in its original form. This helped me identify the actual issues instead of making assumptions based only on reading the SQL.

## 2. Part 1 – Fixing the Broken SQL Migration

I identified three main issues while running and examining the original migration:

- **Incorrect column name:** The rating column was declared as `ratng`, but the CHECK constraint referred to `rating`. This caused an error because the referenced column did not exist. I corrected the column name.

- **Incorrect table creation order:** The `loans` table was created before the `books` table, even though `loans` contained a foreign key referencing `books(id)`. Since the referenced table did not exist yet, the creation failed. I corrected the order so that the `books` table is created before `loans`.

- **Missing Row Level Security policy:** RLS was enabled on the `books` table, but there was no SELECT policy allowing public access. This meant that the catalogue could not be read through the public API even though the table and its data existed. I added a public SELECT policy for books.

After fixing these issues, I verified the tables, constraints, and policies in Supabase.

## 3. Part 2 – Reservations Migration

For reservations, I first considered how the feature should behave in a real library system.

A member should be able to reserve a book that is currently borrowed and should not be able to create multiple active reservations for the same book.

I designed the reservations table with the following fields:

- `id` – Unique identifier for each reservation.
- `member_id` – References the member who made the reservation.
- `book_id` – References the reserved book.
- `reserved_at` – Records when the reservation was created.
- `status` – Tracks the current reservation state.
- `notified_at` – Stores the time at which the member was marked as notified.

I used a TEXT column with a CHECK constraint for the reservation status. The allowed values are:

- `pending` – Reservation is waiting.
- `notified` – The book has become available and the member has been notified.
- `fulfilled` – The reservation has been completed.
- `cancelled` – The reservation has been cancelled.

### Preventing duplicate reservations

I used a partial unique index on `(member_id, book_id)`.

The index applies only when the status is `pending` or `notified`. This prevents a member from having multiple active reservations for the same book while still allowing new reservations after an earlier one has been fulfilled or cancelled.

### Row Level Security

I enabled RLS on the reservations table and created two policies:

- **SELECT policy:** An authenticated member can read only reservations where their `member_id` matches their authenticated user ID.
- **INSERT policy:** A member can insert a reservation only for themselves.

I did not provide general UPDATE or DELETE permissions to members.

I also added indexes to support member-based lookups and retrieving reservations for a book in queue order.

I used the existing `loans` table as the source of information about whether a book is currently borrowed. A loan with a NULL `returned_on` value represents a book that has not yet been returned.

## 4. Part 3 – Popular Books Edge Function

For this part, I implemented a Supabase Edge Function named `popular-books`.

The function returns the three most borrowed books, along with their authors and borrow counts.

The basic working is:

1. The function receives a GET request.
2. It fetches loan records from the database, including the associated book details.
3. It uses the `book_id` from each loan record to maintain borrow counts in a JavaScript Map.
4. Whenever a book appears in another loan record, its count is incremented.
5. Once the counts are calculated, the results are sorted in descending order of borrow count.
6. The top three books are selected and returned as JSON containing the title, author, and borrow count.

The function also handles unsupported HTTP methods and database errors with appropriate responses.

After deploying the function to Supabase, I tested it using Postman to verify that it returned the expected results. I have included a screenshot of the successful response in the screenshots folder.

## 5. Part 4 – Frontend

I created a standalone `index.html` file using HTML, CSS, and vanilla JavaScript.

The intention was to keep the frontend simple and make sure it could run directly in a browser without requiring a framework, build process, or development server.

The page has two main data sources:

- **Book catalogue:** The frontend directly calls the Supabase REST API to fetch the books from the `books` table.
- **Popular books:** The frontend calls the deployed `popular-books` Edge Function to retrieve the three most borrowed books.

The page also includes a search option for the catalogue and displays the book details such as title, author, ISBN, publication year, and total copies.

I used the Supabase publishable key in the frontend because it is intended to be exposed in client-side applications. However, exposing this key does not mean that the database is publicly accessible without restrictions. RLS policies control what unauthenticated and authenticated users are allowed to access.

I tested the frontend by opening the HTML file directly in the browser. I also checked the Network tab in browser Developer Tools to verify that both the catalogue request and the popular-books request were successful and returned the expected data.

Screenshots of both requests and their responses are included.

## 6. Challenges and What I Learned

One of the more challenging parts for me was understanding Row Level Security in Supabase.

Initially, I understood that enabling RLS protects a table, but I needed to understand how policies actually determine which rows a user can read or insert.

I spent time understanding the difference between `USING` and `WITH CHECK`:

- `USING` determines which existing rows a user is allowed to access.
- `WITH CHECK` determines whether a new or updated row satisfies the policy.

To make sure the policies were configured correctly, I also worked with verification queries that checked the policies, constraints, indexes, and RLS status directly in PostgreSQL's system catalogues.

This helped me understand that simply creating a table and enabling RLS is not enough. The actual policies need to be checked as well.

## 7. Known Limitations

The reservation migration tracks the reservation lifecycle, including the `notified` status and `notified_at` timestamp.

However, actual notification delivery, such as sending an email or SMS when a book is returned, has not been implemented. The timestamp is currently intended to record notification status rather than confirm delivery through an external notification service.
