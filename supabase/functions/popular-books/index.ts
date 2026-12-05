import { createClient } from "npm:@supabase/supabase-js@2";

// CORS headers allowing browser requests from both http(s) origins and
// locally opened HTML files (file:// sends Origin: null).
const corsHeaders: Record<string, string> = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "GET, OPTIONS",
};

const PAGE_SIZE = 1000;
const TOP_LIMIT = 3;

interface BookInfo {
  id: string;
  title: string;
  author: string;
}

interface LoanRow {
  book_id: string;
  // PostgREST returns a single object for a many-to-one FK join, or an array
  // depending on generated/inferred types; handle both safely.
  books: BookInfo | BookInfo[] | null;
}

interface PopularBook {
  title: string;
  author: string;
  borrow_count: number;
}

function jsonResponse(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: {
      ...corsHeaders,
      "Content-Type": "application/json",
    },
  });
}

Deno.serve(async (req: Request): Promise<Response> => {
  // Handle CORS preflight requests.
  if (req.method === "OPTIONS") {
    return new Response(null, { status: 204, headers: corsHeaders });
  }

  // Only GET is supported by this endpoint.
  if (req.method !== "GET") {
    return jsonResponse(
      { success: false, error: "Method not allowed. Use GET." },
      405,
    );
  }

  // Read Supabase credentials from server-side environment variables only.
  const supabaseUrl = Deno.env.get("SUPABASE_URL");
  const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");

  if (!supabaseUrl || !serviceRoleKey) {
    return jsonResponse(
      { success: false, error: "Missing Supabase server configuration." },
      500,
    );
  }

  // Use the service-role client inside the Edge Function so it can read all
  // loan records across members without weakening RLS on the `loans` table.
  const supabase = createClient(supabaseUrl, serviceRoleKey, {
    auth: {
      persistSession: false,
      autoRefreshToken: false,
    },
  });

  try {
    const counts = new Map<string, PopularBook>();
    let from = 0;

    // Paginate through all loans (both active and returned) so we never
    // silently miss rows due to PostgREST's default 1,000-row response limit.
    while (true) {
      const { data, error } = await supabase
        .from("loans")
        .select("book_id, books ( id, title, author )")
        .order("id", { ascending: true })
        .range(from, from + PAGE_SIZE - 1);

      if (error) {
        console.error("Failed to query loans:", error.message);
        return jsonResponse(
          { success: false, error: "Failed to fetch popular books." },
          500,
        );
      }

      const rows = (data ?? []) as unknown as LoanRow[];
      if (rows.length === 0) {
        break;
      }

      for (const row of rows) {
        const book = Array.isArray(row.books) ? row.books[0] : row.books;
        if (!book) continue;

        const existing = counts.get(row.book_id);
        if (existing) {
          existing.borrow_count += 1;
        } else {
          counts.set(row.book_id, {
            title: book.title,
            author: book.author,
            borrow_count: 1,
          });
        }
      }

      if (rows.length < PAGE_SIZE) {
        break;
      }

      from += PAGE_SIZE;
    }

    // Sort by borrow_count descending, then by title ascending for deterministic ties.
    const topBooks = Array.from(counts.values())
      .sort((a, b) => {
        if (b.borrow_count !== a.borrow_count) {
          return b.borrow_count - a.borrow_count;
        }
        return a.title.localeCompare(b.title);
      })
      .slice(0, TOP_LIMIT);

    return jsonResponse({
      success: true,
      data: topBooks,
    });
  } catch (err) {
    console.error("Unexpected error in popular-books:", err);
    return jsonResponse(
      { success: false, error: "Internal server error." },
      500,
    );
  }
});
