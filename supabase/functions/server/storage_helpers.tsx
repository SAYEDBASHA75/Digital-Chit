/**
 * storage_helpers.tsx
 * ─────────────────────────────────────────────────────────────
 * Supabase Storage & DB helper functions for the Digital Chit
 * Fund platform.  Import from the main server index.tsx:
 *
 *   import * as storage from "./storage_helpers.tsx";
 *
 * All functions are async and log errors without re-throwing so
 * callers can decide how to handle failures via the return value.
 * ─────────────────────────────────────────────────────────────
 */

import { createClient } from "jsr:@supabase/supabase-js@2.49.8";

/** Supabase Storage bucket that holds all KYC documents. */
const DOCS_BUCKET = "make-ca64c5bf-docs";

// ─── Types ───────────────────────────────────────────────────

export interface GalleryEntry {
  user_id: string;
  doc_type: string;
  hog_projected: unknown[] | null;
  phash: string | null;
}

export interface ContributionScheduleRow {
  group_id: string;
  user_id: string;
  month: number;
  amount: number;
  due_date: string;    // ISO date string "YYYY-MM-DD"
  status: string;
}

// ─── 1. storeKycDocument ─────────────────────────────────────

/**
 * Decode a base64 image and upload it to Supabase Storage.
 *
 * @param supabase   - Authenticated Supabase client
 * @param userId     - Owner's UUID
 * @param docType    - e.g. "aadhaarFront" | "panCard" | "selfie"
 * @param base64Data - Raw base64 string (no data-URI prefix required)
 * @param fileName   - Desired file name including extension, e.g. "aadhaar_front.jpg"
 * @returns          Storage key (path inside the bucket) or null on failure
 */
export async function storeKycDocument(
  supabase: ReturnType<typeof createClient>,
  userId: string,
  docType: string,
  base64Data: string,
  fileName: string
): Promise<string | null> {
  try {
    // Strip optional data-URI prefix so the caller can pass either form.
    const stripped = base64Data.includes(",")
      ? base64Data.split(",")[1]
      : base64Data;

    // Decode base64 to Uint8Array
    const binary = atob(stripped);
    const bytes = new Uint8Array(binary.length);
    for (let i = 0; i < binary.length; i++) {
      bytes[i] = binary.charCodeAt(i);
    }

    // Build a stable, namespaced storage path
    const storageKey = `kyc/${userId}/${docType}/${fileName}`;

    const { error } = await supabase.storage
      .from(DOCS_BUCKET)
      .upload(storageKey, bytes, {
        upsert: true,
        contentType: detectMimeType(fileName),
      });

    if (error) {
      console.log("[storeKycDocument] Upload error:", error.message);
      return null;
    }

    return storageKey;
  } catch (err) {
    console.log("[storeKycDocument] Unexpected error:", err);
    return null;
  }
}


// ─── 2. getKycDocumentUrl ─────────────────────────────────────

/**
 * Generate a signed URL for a stored KYC document, valid for 1 hour.
 *
 * @param supabase   - Authenticated Supabase client
 * @param storageKey - Path returned by storeKycDocument
 * @returns          Signed URL string or null on failure
 */
export async function getKycDocumentUrl(
  supabase: ReturnType<typeof createClient>,
  storageKey: string
): Promise<string | null> {
  try {
    const { data, error } = await supabase.storage
      .from(DOCS_BUCKET)
      .createSignedUrl(storageKey, 60 * 60); // 3600 seconds = 1 hour

    if (error) {
      console.log("[getKycDocumentUrl] Signed URL error:", error.message);
      return null;
    }

    return data?.signedUrl ?? null;
  } catch (err) {
    console.log("[getKycDocumentUrl] Unexpected error:", err);
    return null;
  }
}


// ─── 3. storeGalleryVector ────────────────────────────────────

/**
 * Upsert the AI duplicate-detection vector and perceptual hash for a
 * user document into the user_documents table.
 *
 * The row identified by (user_id, doc_type) must already exist
 * (created when the document was originally uploaded).
 *
 * @param supabase      - Authenticated Supabase client
 * @param userId        - Owner's UUID
 * @param docType       - Document type key
 * @param hogProjected  - Array of floats (HOG PCA projection)
 * @param phash         - Perceptual hash hex string
 * @returns             true on success, false on failure
 */
export async function storeGalleryVector(
  supabase: ReturnType<typeof createClient>,
  userId: string,
  docType: string,
  hogProjected: number[],
  phash: string
): Promise<boolean> {
  try {
    const { error } = await supabase
      .from("user_documents")
      .update({
        gallery_vector: hogProjected,
        phash,
      })
      .eq("user_id", userId)
      .eq("doc_type", docType);

    if (error) {
      console.log("[storeGalleryVector] Update error:", error.message);
      return false;
    }

    return true;
  } catch (err) {
    console.log("[storeGalleryVector] Unexpected error:", err);
    return false;
  }
}


// ─── 4. fetchGalleryForDocType ────────────────────────────────

/**
 * Fetch all gallery entries for a given document type, excluding one
 * user (typically the user being checked for duplicates).
 *
 * Returns only rows that have a gallery_vector stored (non-null).
 *
 * @param supabase      - Authenticated Supabase client
 * @param docType       - Document type to match
 * @param excludeUserId - UUID to exclude from results
 * @returns             Array of GalleryEntry objects
 */
export async function fetchGalleryForDocType(
  supabase: ReturnType<typeof createClient>,
  docType: string,
  excludeUserId: string
): Promise<GalleryEntry[]> {
  try {
    const { data, error } = await supabase
      .from("user_documents")
      .select("user_id, doc_type, gallery_vector, phash")
      .eq("doc_type", docType)
      .neq("user_id", excludeUserId)
      .not("gallery_vector", "is", null);

    if (error) {
      console.log("[fetchGalleryForDocType] Query error:", error.message);
      return [];
    }

    return (data ?? []).map((row: Record<string, unknown>) => ({
      user_id:       row.user_id as string,
      doc_type:      row.doc_type as string,
      hog_projected: row.gallery_vector as unknown[] | null,
      phash:         row.phash as string | null,
    }));
  } catch (err) {
    console.log("[fetchGalleryForDocType] Unexpected error:", err);
    return [];
  }
}


// ─── 5. logAuditEvent ────────────────────────────────────────

/**
 * Insert a row into the audit_log table.
 *
 * @param supabase   - Authenticated Supabase client
 * @param userId     - UUID of the acting user (may be null for system events)
 * @param action     - Short action name, e.g. "kyc.submit" | "group.create"
 * @param tableName  - Database table affected (optional)
 * @param recordId   - Primary key of the affected record as a string (optional)
 * @param newData    - Sanitised new state to log (do NOT include secrets)
 * @returns          true on success, false on failure
 */
export async function logAuditEvent(
  supabase: ReturnType<typeof createClient>,
  userId: string | null,
  action: string,
  tableName: string | null,
  recordId: string | null,
  newData: Record<string, unknown> | null
): Promise<boolean> {
  try {
    const { error } = await supabase
      .from("audit_log")
      .insert({
        user_id:    userId,
        action,
        table_name: tableName,
        record_id:  recordId,
        new_data:   newData,
      });

    if (error) {
      console.log("[logAuditEvent] Insert error:", error.message);
      return false;
    }

    return true;
  } catch (err) {
    console.log("[logAuditEvent] Unexpected error:", err);
    return false;
  }
}


// ─── 6. createContributionSchedule ───────────────────────────

/**
 * Manually create all future contribution_schedule rows for a
 * (group, user) pair.  This mirrors the database trigger
 * fn_auto_create_contribution_schedule but can be called from
 * application code when the trigger is not available or needs
 * to be re-run (e.g. after a member re-joins).
 *
 * Uses upsert with ignoreDuplicates so it is safe to call
 * multiple times without creating duplicate rows.
 *
 * @param supabase            - Authenticated Supabase client
 * @param groupId             - UUID of the chit group
 * @param userId              - UUID of the member
 * @param duration            - Total number of months in the chit cycle
 * @param monthlyContribution - Fixed monthly amount in INR
 * @param startDate           - Cycle start date (ISO string "YYYY-MM-DD")
 * @returns                   Array of inserted/existing schedule rows, or [] on error
 */
export async function createContributionSchedule(
  supabase: ReturnType<typeof createClient>,
  groupId: string,
  userId: string,
  duration: number,
  monthlyContribution: number,
  startDate: string
): Promise<ContributionScheduleRow[]> {
  try {
    const start = new Date(startDate);
    if (isNaN(start.getTime())) {
      console.log("[createContributionSchedule] Invalid startDate:", startDate);
      return [];
    }

    const rows: Omit<ContributionScheduleRow, never>[] = [];

    for (let month = 1; month <= duration; month++) {
      // due_date = start + (month - 1) calendar months
      const due = new Date(start);
      due.setMonth(due.getMonth() + (month - 1));
      const dueDate = due.toISOString().split("T")[0]; // "YYYY-MM-DD"

      rows.push({
        group_id: groupId,
        user_id:  userId,
        month,
        amount:   monthlyContribution,
        due_date: dueDate,
        status:   "pending",
      });
    }

    const { data, error } = await supabase
      .from("contribution_schedules")
      .upsert(rows, {
        onConflict:       "group_id,user_id,month",
        ignoreDuplicates: true,
      })
      .select("group_id, user_id, month, amount, due_date, status");

    if (error) {
      console.log("[createContributionSchedule] Upsert error:", error.message);
      return [];
    }

    return (data ?? []) as ContributionScheduleRow[];
  } catch (err) {
    console.log("[createContributionSchedule] Unexpected error:", err);
    return [];
  }
}


// ─── Internal helpers ─────────────────────────────────────────

/**
 * Derive a MIME type from a file name extension.
 * Falls back to application/octet-stream for unknown extensions.
 */
function detectMimeType(fileName: string): string {
  const ext = fileName.split(".").pop()?.toLowerCase() ?? "";
  const mimeMap: Record<string, string> = {
    jpg:  "image/jpeg",
    jpeg: "image/jpeg",
    png:  "image/png",
    gif:  "image/gif",
    webp: "image/webp",
    pdf:  "application/pdf",
    heic: "image/heic",
    heif: "image/heif",
  };
  return mimeMap[ext] ?? "application/octet-stream";
}
