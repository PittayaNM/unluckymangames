# UnluckyManGames - Auto Setup Script
# Run this from your project root: C:\Users\pitta\unluckymangames
# Usage: powershell -ExecutionPolicy Bypass -File setup-unluckymangames.ps1

Write-Host "Setting up UnluckyManGames..." -ForegroundColor Cyan

# Create directories
$dirs = @(
    "lib",
    "app",
    "app/patch/[slug]",
    "app/admin",
    "components"
)
foreach ($d in $dirs) {
    New-Item -ItemType Directory -Path $d -Force | Out-Null
}

# ============================================================
# lib/appwrite.ts
# ============================================================
@'
import { Client, Databases, Storage, Account, Query, ID } from "appwrite";

const client = new Client()
  .setEndpoint("https://fra.cloud.appwrite.io/v1")
  .setProject("6a10b92e001bb4eb6d22");

export const account = new Account(client);
export const database = new Databases(client);
export const storage = new Storage(client);

export const DATABASE_ID = "main";
export const PATCHES_COL = "patches";
export const THUMB_BUCKET = "thumbnails";

export { Query, ID };
'@ | Set-Content -Path "lib/appwrite.ts" -Encoding UTF8

# ============================================================
# app/layout.tsx
# ============================================================
@'
import type { Metadata } from "next";
import "./globals.css";

export const metadata: Metadata = {
  title: "UnluckyManGames - Game Patches & Mods",
  description: "Free game patches, translations, and mods. Download without signup.",
};

export default function RootLayout({ children }: { children: React.ReactNode }) {
  return (
    <html lang="en" className="dark">
      <head>
        <link rel="preconnect" href="https://fonts.googleapis.com" />
        <link rel="preconnect" href="https://fonts.gstatic.com" crossOrigin="anonymous" />
        <link href="https://fonts.googleapis.com/css2?family=Space+Mono:wght@400;700&family=DM+Sans:wght@400;500;700;800&display=swap" rel="stylesheet" />
      </head>
      <body className="bg-[#09090b] text-gray-200 min-h-screen font-sans antialiased">
        {children}
      </body>
    </html>
  );
}
'@ | Set-Content -Path "app/layout.tsx" -Encoding UTF8

# ============================================================
# app/globals.css (overwrite default)
# ============================================================
@'
@import "tailwindcss";

:root {
  --accent: #ff3c6f;
  --accent-dim: rgba(255, 60, 111, 0.15);
}

body {
  font-family: "DM Sans", system-ui, sans-serif;
}

.font-mono-game {
  font-family: "Space Mono", monospace;
}

::-webkit-scrollbar {
  width: 6px;
}
::-webkit-scrollbar-thumb {
  background: #333;
  border-radius: 3px;
}

@keyframes fadeUp {
  from { opacity: 0; transform: translateY(12px); }
  to { opacity: 1; transform: translateY(0); }
}
.animate-fade-up {
  animation: fadeUp 0.4s ease forwards;
}

@keyframes skeleton {
  0%, 100% { opacity: 0.05; }
  50% { opacity: 0.1; }
}
.animate-skeleton {
  animation: skeleton 1.5s ease-in-out infinite;
}
'@ | Set-Content -Path "app/globals.css" -Encoding UTF8

# ============================================================
# components/Navbar.tsx
# ============================================================
@'
"use client";
import Link from "next/link";

export default function Navbar() {
  return (
    <nav className="sticky top-0 z-50 border-b border-white/5 bg-[#09090b]/90 backdrop-blur-md">
      <div className="max-w-5xl mx-auto px-4 py-3 flex justify-between items-center">
        <Link href="/" className="flex items-center gap-2.5">
          <span className="text-2xl">💀</span>
          <div>
            <div className="font-mono-game text-sm font-bold tracking-tight text-gray-100">
              Unlucky<span className="text-[var(--accent)]">Man</span>Games
            </div>
            <div className="text-[9px] text-gray-600 font-mono tracking-widest uppercase">
              Patches & Mods
            </div>
          </div>
        </Link>
        <Link
          href="/admin"
          className="text-xs font-bold px-3 py-1.5 rounded-md border border-[var(--accent)]/20 bg-[var(--accent-dim)] text-[var(--accent)] hover:bg-[var(--accent)]/20 transition"
        >
          Admin
        </Link>
      </div>
    </nav>
  );
}
'@ | Set-Content -Path "components/Navbar.tsx" -Encoding UTF8

# ============================================================
# components/PatchCard.tsx
# ============================================================
@'
"use client";
import Link from "next/link";
import { storage, THUMB_BUCKET } from "@/lib/appwrite";

interface Patch {
  $id: string;
  title: string;
  slug: string;
  gameName: string;
  version: string;
  thumbnailId?: string;
  downloads: number;
  fileSize?: string;
  tags?: string[];
  createdAt?: string;
}

const ACCENTS = ["#ff3c6f","#00e5ff","#b388ff","#ffab40","#69f0ae","#ff6e40"];

function getAccent(id: string) {
  let hash = 0;
  for (let i = 0; i < id.length; i++) hash = id.charCodeAt(i) + ((hash << 5) - hash);
  return ACCENTS[Math.abs(hash) % ACCENTS.length];
}

function formatDownloads(n: number) {
  if (n >= 1000) return (n / 1000).toFixed(1) + "K";
  return n.toString();
}

function timeAgo(dateStr?: string) {
  if (!dateStr) return "";
  const days = Math.floor((Date.now() - new Date(dateStr).getTime()) / 86400000);
  if (days === 0) return "Today";
  if (days === 1) return "Yesterday";
  return `${days}d ago`;
}

export default function PatchCard({ patch }: { patch: Patch }) {
  const c = getAccent(patch.$id);

  const thumbUrl = patch.thumbnailId
    ? storage.getFilePreview(THUMB_BUCKET, patch.thumbnailId, 400, 250).toString()
    : null;

  return (
    <Link href={`/patch/${patch.slug}`}>
      <div
        className="group rounded-xl overflow-hidden border border-white/5 bg-white/[0.02] hover:bg-white/[0.05] transition-all duration-300 hover:-translate-y-1 cursor-pointer"
        style={{ ["--card-accent" as string]: c }}
      >
        {/* Thumbnail */}
        <div
          className="h-36 flex items-center justify-center border-b border-white/5 bg-cover bg-center relative"
          style={
            thumbUrl
              ? { backgroundImage: `url(${thumbUrl})` }
              : { background: `linear-gradient(135deg, ${c}12, ${c}04)` }
          }
        >
          {!thumbUrl && <span className="text-4xl opacity-20">🎮</span>}
          <span
            className="absolute top-2 right-2 text-[10px] font-bold font-mono px-1.5 py-0.5 rounded"
            style={{ background: c + "22", color: c }}
          >
            v{patch.version}
          </span>
        </div>

        {/* Info */}
        <div className="p-3">
          <div className="text-[10px] text-gray-500 font-mono mb-0.5">
            {patch.gameName}
          </div>
          <div className="text-sm font-bold text-gray-100 tracking-tight">
            {patch.title}
          </div>

          {patch.tags && patch.tags.length > 0 && (
            <div className="flex gap-1 flex-wrap mt-2">
              {patch.tags.map((t) => (
                <span
                  key={t}
                  className="text-[9px] text-gray-400 bg-white/5 px-1.5 py-0.5 rounded font-mono"
                >
                  {t}
                </span>
              ))}
            </div>
          )}

          <div className="flex justify-between items-center mt-3 text-[11px] text-gray-500">
            <span className="flex items-center gap-1">
              ⬇ {formatDownloads(patch.downloads)}
              {patch.fileSize && <span className="ml-2">📁 {patch.fileSize}</span>}
            </span>
            <span>{timeAgo(patch.createdAt)}</span>
          </div>
        </div>
      </div>
    </Link>
  );
}
'@ | Set-Content -Path "components/PatchCard.tsx" -Encoding UTF8

# ============================================================
# components/TagFilter.tsx
# ============================================================
@'
"use client";

interface TagFilterProps {
  tags: string[];
  active: string | null;
  onSelect: (tag: string | null) => void;
}

export default function TagFilter({ tags, active, onSelect }: TagFilterProps) {
  return (
    <div className="flex gap-1.5 flex-wrap">
      <button
        onClick={() => onSelect(null)}
        className={`text-[11px] px-2.5 py-1 rounded font-mono font-semibold transition ${
          !active
            ? "bg-[var(--accent-dim)] text-[var(--accent)]"
            : "bg-white/[0.03] text-gray-500 hover:text-gray-300"
        }`}
      >
        All
      </button>
      {tags.map((t) => (
        <button
          key={t}
          onClick={() => onSelect(active === t ? null : t)}
          className={`text-[11px] px-2.5 py-1 rounded font-mono font-semibold transition ${
            active === t
              ? "bg-[var(--accent-dim)] text-[var(--accent)]"
              : "bg-white/[0.03] text-gray-500 hover:text-gray-300"
          }`}
        >
          {t}
        </button>
      ))}
    </div>
  );
}
'@ | Set-Content -Path "components/TagFilter.tsx" -Encoding UTF8

# ============================================================
# app/page.tsx (Homepage)
# ============================================================
@'
"use client";
import { useEffect, useState } from "react";
import Navbar from "@/components/Navbar";
import PatchCard from "@/components/PatchCard";
import TagFilter from "@/components/TagFilter";
import { database, DATABASE_ID, PATCHES_COL, Query } from "@/lib/appwrite";

interface Patch {
  $id: string;
  title: string;
  slug: string;
  gameName: string;
  description: string;
  version: string;
  thumbnailId?: string;
  downloadUrl: string;
  fileSize?: string;
  tags?: string[];
  downloads: number;
  createdAt?: string;
}

export default function Home() {
  const [patches, setPatches] = useState<Patch[]>([]);
  const [loading, setLoading] = useState(true);
  const [search, setSearch] = useState("");
  const [activeTag, setActiveTag] = useState<string | null>(null);

  useEffect(() => {
    loadPatches();
  }, []);

  async function loadPatches() {
    try {
      const res = await database.listDocuments(DATABASE_ID, PATCHES_COL, [
        Query.orderDesc("createdAt"),
        Query.limit(100),
      ]);
      setPatches(res.documents as unknown as Patch[]);
    } catch (err) {
      console.error("Failed to load patches:", err);
    } finally {
      setLoading(false);
    }
  }

  const allTags = [...new Set(patches.flatMap((p) => p.tags || []))].sort();

  const filtered = patches.filter((p) => {
    const q = search.toLowerCase();
    const matchSearch =
      !search ||
      p.title.toLowerCase().includes(q) ||
      p.gameName.toLowerCase().includes(q);
    const matchTag = !activeTag || (p.tags && p.tags.includes(activeTag));
    return matchSearch && matchTag;
  });

  const totalDownloads = patches.reduce((s, p) => s + (p.downloads || 0), 0);

  return (
    <>
      <Navbar />
      <main className="max-w-5xl mx-auto px-4 py-8">
        {/* Hero */}
        <div className="text-center mb-8 animate-fade-up">
          <h1 className="text-3xl font-extrabold tracking-tight bg-gradient-to-r from-[var(--accent)] to-orange-400 bg-clip-text text-transparent">
            Game Patches & Mods
          </h1>
          <p className="text-gray-500 text-sm mt-2 max-w-md mx-auto">
            My personal collection of patches, translations, and mods. Free to
            download — no signup required.
          </p>
        </div>

        {/* Search */}
        <div className="flex items-center gap-2 bg-white/[0.03] border border-white/5 rounded-lg px-3 py-2.5 mb-3 animate-fade-up">
          <span className="text-gray-500 text-sm">🔍</span>
          <input
            value={search}
            onChange={(e) => setSearch(e.target.value)}
            placeholder="Search by game or patch name..."
            className="bg-transparent outline-none text-sm text-gray-300 flex-1 placeholder-gray-600"
          />
          {search && (
            <button
              onClick={() => setSearch("")}
              className="text-gray-500 hover:text-white text-lg"
            >
              ×
            </button>
          )}
        </div>

        {/* Tags */}
        {allTags.length > 0 && (
          <div className="mb-5 animate-fade-up">
            <TagFilter tags={allTags} active={activeTag} onSelect={setActiveTag} />
          </div>
        )}

        {/* Stats */}
        <div className="flex gap-4 text-xs text-gray-500 mb-5">
          <span>{patches.length} patches</span>
          <span>•</span>
          <span>{totalDownloads.toLocaleString()} total downloads</span>
        </div>

        {/* Loading */}
        {loading && (
          <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 gap-4">
            {[1, 2, 3, 4, 5, 6].map((i) => (
              <div key={i} className="rounded-xl border border-white/5 overflow-hidden">
                <div className="h-36 bg-white/5 animate-skeleton" />
                <div className="p-3 space-y-2">
                  <div className="h-3 bg-white/5 rounded animate-skeleton w-1/3" />
                  <div className="h-4 bg-white/5 rounded animate-skeleton w-2/3" />
                  <div className="h-3 bg-white/5 rounded animate-skeleton w-1/2" />
                </div>
              </div>
            ))}
          </div>
        )}

        {/* Grid */}
        {!loading && (
          <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 gap-4 animate-fade-up">
            {filtered.map((p) => (
              <PatchCard key={p.$id} patch={p} />
            ))}
          </div>
        )}

        {!loading && filtered.length === 0 && (
          <div className="text-center py-16 text-gray-500">
            <div className="text-4xl mb-3">🔍</div>
            <p>No patches found.</p>
          </div>
        )}

        {/* Footer */}
        <footer className="mt-16 pt-4 border-t border-white/5 text-center text-[10px] text-gray-700">
          UnluckyManGames © {new Date().getFullYear()} — All patches are my own
          work. Original game files not included.
        </footer>
      </main>
    </>
  );
}
'@ | Set-Content -Path "app/page.tsx" -Encoding UTF8

# ============================================================
# app/patch/[slug]/page.tsx (Detail Page)
# ============================================================
@'
"use client";
import { useEffect, useState } from "react";
import { useParams, useRouter } from "next/navigation";
import Navbar from "@/components/Navbar";
import {
  database,
  storage,
  DATABASE_ID,
  PATCHES_COL,
  THUMB_BUCKET,
  Query,
} from "@/lib/appwrite";

interface Patch {
  $id: string;
  title: string;
  slug: string;
  gameName: string;
  description: string;
  version: string;
  thumbnailId?: string;
  downloadUrl: string;
  fileSize?: string;
  tags?: string[];
  downloads: number;
  createdAt?: string;
}

function detectHost(url: string): string {
  if (!url) return "";
  if (url.includes("mega.nz") || url.includes("mega.co")) return "Mega.nz";
  if (url.includes("drive.google")) return "Google Drive";
  if (url.includes("mediafire")) return "MediaFire";
  if (url.includes("github")) return "GitHub";
  if (url.includes("dropbox")) return "Dropbox";
  return "External link";
}

function formatDownloads(n: number) {
  if (n >= 1000) return (n / 1000).toFixed(1) + "K";
  return n.toString();
}

export default function PatchDetail() {
  const params = useParams();
  const router = useRouter();
  const slug = params?.slug as string;

  const [patch, setPatch] = useState<Patch | null>(null);
  const [loading, setLoading] = useState(true);
  const [dlState, setDlState] = useState<"idle" | "loading" | "done">("idle");
  const [notFound, setNotFound] = useState(false);

  useEffect(() => {
    if (slug) loadPatch();
  }, [slug]);

  async function loadPatch() {
    try {
      const res = await database.listDocuments(DATABASE_ID, PATCHES_COL, [
        Query.equal("slug", slug),
        Query.limit(1),
      ]);
      if (res.documents.length === 0) {
        setNotFound(true);
      } else {
        setPatch(res.documents[0] as unknown as Patch);
      }
    } catch {
      setNotFound(true);
    } finally {
      setLoading(false);
    }
  }

  async function handleDownload() {
    if (!patch || dlState !== "idle") return;
    setDlState("loading");
    try {
      await database.updateDocument(DATABASE_ID, PATCHES_COL, patch.$id, {
        downloads: (patch.downloads || 0) + 1,
      });
      setPatch({ ...patch, downloads: (patch.downloads || 0) + 1 });
      window.open(patch.downloadUrl, "_blank");
      setDlState("done");
      setTimeout(() => setDlState("idle"), 3000);
    } catch (err) {
      console.error("Download error:", err);
      // Still open the link even if counter fails
      window.open(patch.downloadUrl, "_blank");
      setDlState("idle");
    }
  }

  const thumbUrl =
    patch?.thumbnailId
      ? storage.getFilePreview(THUMB_BUCKET, patch.thumbnailId, 500, 350).toString()
      : null;

  if (loading) {
    return (
      <>
        <Navbar />
        <main className="max-w-4xl mx-auto px-4 py-10">
          <div className="h-6 w-16 bg-white/5 rounded animate-skeleton mb-6" />
          <div className="flex gap-6 flex-wrap">
            <div className="w-64 h-48 bg-white/5 rounded-xl animate-skeleton" />
            <div className="flex-1 min-w-[250px] space-y-3">
              <div className="h-4 w-32 bg-white/5 rounded animate-skeleton" />
              <div className="h-7 w-64 bg-white/5 rounded animate-skeleton" />
              <div className="h-20 bg-white/5 rounded animate-skeleton" />
            </div>
          </div>
        </main>
      </>
    );
  }

  if (notFound) {
    return (
      <>
        <Navbar />
        <main className="max-w-4xl mx-auto px-4 py-20 text-center">
          <div className="text-5xl mb-4">😵</div>
          <h1 className="text-xl font-bold text-gray-300 mb-2">Patch not found</h1>
          <p className="text-gray-500 text-sm mb-6">
            This patch doesn&apos;t exist or was removed.
          </p>
          <button
            onClick={() => router.push("/")}
            className="text-sm text-[var(--accent)] hover:underline"
          >
            ← Back to homepage
          </button>
        </main>
      </>
    );
  }

  return (
    <>
      <Navbar />
      <main className="max-w-4xl mx-auto px-4 py-8 animate-fade-up">
        <button
          onClick={() => router.push("/")}
          className="text-sm text-gray-500 hover:text-white transition mb-6 flex items-center gap-1"
        >
          ← Back
        </button>

        <div className="flex gap-6 flex-wrap">
          {/* Thumbnail */}
          <div
            className="w-64 h-48 rounded-xl flex-shrink-0 flex items-center justify-center border border-white/10 bg-cover bg-center"
            style={
              thumbUrl
                ? { backgroundImage: `url(${thumbUrl})` }
                : { background: "linear-gradient(135deg, #ff3c6f12, #ff3c6f04)" }
            }
          >
            {!thumbUrl && <span className="text-6xl opacity-20">🎮</span>}
          </div>

          {/* Info */}
          <div className="flex-1 min-w-[250px]">
            <div className="text-xs text-gray-500 font-mono mb-1">
              {patch!.gameName}
            </div>
            <h1 className="text-2xl font-extrabold text-gray-100 tracking-tight">
              {patch!.title}
            </h1>

            {patch!.tags && patch!.tags.length > 0 && (
              <div className="flex gap-1.5 mt-2.5">
                {patch!.tags.map((t) => (
                  <span
                    key={t}
                    className="text-[10px] font-mono font-semibold px-2 py-0.5 rounded bg-[var(--accent-dim)] text-[var(--accent)]"
                  >
                    {t}
                  </span>
                ))}
              </div>
            )}

            <p className="text-sm text-gray-400 leading-relaxed mt-4 whitespace-pre-line">
              {patch!.description}
            </p>

            <div className="flex gap-5 mt-4 text-xs text-gray-500">
              <span>📦 v{patch!.version}</span>
              {patch!.fileSize && <span>📁 {patch!.fileSize}</span>}
              <span>⬇ {formatDownloads(patch!.downloads)} downloads</span>
            </div>

            {/* Download Button */}
            <button
              onClick={handleDownload}
              disabled={dlState !== "idle"}
              className={`mt-5 px-6 py-2.5 rounded-lg text-sm font-bold flex items-center gap-2 transition-all ${
                dlState === "done"
                  ? "bg-green-900/40 text-green-400"
                  : dlState === "loading"
                  ? "bg-gray-800 text-gray-500"
                  : "bg-[var(--accent)] text-black hover:brightness-110 shadow-lg shadow-[var(--accent)]/20"
              }`}
            >
              ⬇{" "}
              {dlState === "loading"
                ? "Preparing..."
                : dlState === "done"
                ? "Download Started ✓"
                : "Download Patch"}
            </button>

            {/* Host detection */}
            {patch!.downloadUrl && (
              <p className="text-[10px] text-gray-600 mt-2">
                Download hosted on {detectHost(patch!.downloadUrl)}
              </p>
            )}
          </div>
        </div>
      </main>
    </>
  );
}
'@ | Set-Content -Path "app/patch/[slug]/page.tsx" -Encoding UTF8

# ============================================================
# app/admin/page.tsx (Admin Panel)
# ============================================================
@'
"use client";
import { useEffect, useState } from "react";
import Navbar from "@/components/Navbar";
import {
  account,
  database,
  storage,
  DATABASE_ID,
  PATCHES_COL,
  THUMB_BUCKET,
  Query,
  ID,
} from "@/lib/appwrite";

interface Patch {
  $id: string;
  title: string;
  slug: string;
  gameName: string;
  description: string;
  version: string;
  thumbnailId?: string;
  downloadUrl: string;
  fileSize?: string;
  tags?: string[];
  downloads: number;
  createdAt?: string;
}

function slugify(text: string): string {
  return text
    .toLowerCase()
    .replace(/[^a-z0-9]+/g, "-")
    .replace(/^-|-$/g, "");
}

export default function AdminPage() {
  const [user, setUser] = useState<unknown>(null);
  const [email, setEmail] = useState("");
  const [password, setPassword] = useState("");
  const [loginError, setLoginError] = useState("");
  const [loading, setLoading] = useState(true);

  // Patches list
  const [patches, setPatches] = useState<Patch[]>([]);

  // Form state
  const [editingId, setEditingId] = useState<string | null>(null);
  const [title, setTitle] = useState("");
  const [slug, setSlug] = useState("");
  const [gameName, setGameName] = useState("");
  const [description, setDescription] = useState("");
  const [version, setVersion] = useState("");
  const [tagsInput, setTagsInput] = useState("");
  const [downloadUrl, setDownloadUrl] = useState("");
  const [fileSize, setFileSize] = useState("");
  const [thumbFile, setThumbFile] = useState<File | null>(null);
  const [submitting, setSubmitting] = useState(false);
  const [toast, setToast] = useState<{ msg: string; type: "ok" | "err" } | null>(null);

  useEffect(() => {
    checkSession();
  }, []);

  async function checkSession() {
    try {
      const u = await account.get();
      setUser(u);
      await loadPatches();
    } catch {
      setUser(null);
    } finally {
      setLoading(false);
    }
  }

  async function handleLogin(e: React.FormEvent) {
    e.preventDefault();
    setLoginError("");
    try {
      await account.createEmailPasswordSession(email, password);
      const u = await account.get();
      setUser(u);
      await loadPatches();
    } catch (err: unknown) {
      setLoginError((err as Error).message || "Login failed");
    }
  }

  async function handleLogout() {
    await account.deleteSession("current");
    setUser(null);
    setPatches([]);
  }

  async function loadPatches() {
    try {
      const res = await database.listDocuments(DATABASE_ID, PATCHES_COL, [
        Query.orderDesc("createdAt"),
        Query.limit(100),
      ]);
      setPatches(res.documents as unknown as Patch[]);
    } catch (err) {
      console.error(err);
    }
  }

  function showToast(msg: string, type: "ok" | "err") {
    setToast({ msg, type });
    setTimeout(() => setToast(null), 3000);
  }

  function resetForm() {
    setEditingId(null);
    setTitle("");
    setSlug("");
    setGameName("");
    setDescription("");
    setVersion("");
    setTagsInput("");
    setDownloadUrl("");
    setFileSize("");
    setThumbFile(null);
  }

  function startEdit(p: Patch) {
    setEditingId(p.$id);
    setTitle(p.title);
    setSlug(p.slug);
    setGameName(p.gameName);
    setDescription(p.description);
    setVersion(p.version);
    setTagsInput((p.tags || []).join(", "));
    setDownloadUrl(p.downloadUrl);
    setFileSize(p.fileSize || "");
    setThumbFile(null);
    window.scrollTo({ top: 0, behavior: "smooth" });
  }

  async function handleSubmit(e: React.FormEvent) {
    e.preventDefault();
    if (!title || !gameName || !downloadUrl || !version) {
      showToast("Fill in all required fields", "err");
      return;
    }
    setSubmitting(true);

    try {
      let thumbnailId: string | undefined;

      // Upload thumbnail if new file selected
      if (thumbFile) {
        const uploaded = await storage.createFile(THUMB_BUCKET, ID.unique(), thumbFile);
        thumbnailId = uploaded.$id;

        // Delete old thumbnail if editing
        if (editingId) {
          const oldPatch = patches.find((p) => p.$id === editingId);
          if (oldPatch?.thumbnailId) {
            try {
              await storage.deleteFile(THUMB_BUCKET, oldPatch.thumbnailId);
            } catch {}
          }
        }
      }

      const tags = tagsInput
        .split(",")
        .map((t) => t.trim())
        .filter(Boolean);

      const data: Record<string, unknown> = {
        title,
        slug: slug || slugify(title),
        gameName,
        description,
        version,
        downloadUrl,
        fileSize: fileSize || null,
        tags,
      };

      if (thumbnailId) data.thumbnailId = thumbnailId;

      if (editingId) {
        await database.updateDocument(DATABASE_ID, PATCHES_COL, editingId, data);
        showToast("Patch updated!", "ok");
      } else {
        data.downloads = 0;
        data.createdAt = new Date().toISOString();
        if (!thumbnailId) data.thumbnailId = null;
        await database.createDocument(DATABASE_ID, PATCHES_COL, ID.unique(), data);
        showToast("Patch created!", "ok");
      }

      resetForm();
      await loadPatches();
    } catch (err: unknown) {
      showToast((err as Error).message || "Something went wrong", "err");
    } finally {
      setSubmitting(false);
    }
  }

  async function handleDelete(p: Patch) {
    if (!confirm(`Delete "${p.title}"? This cannot be undone.`)) return;
    try {
      if (p.thumbnailId) {
        try {
          await storage.deleteFile(THUMB_BUCKET, p.thumbnailId);
        } catch {}
      }
      await database.deleteDocument(DATABASE_ID, PATCHES_COL, p.$id);
      showToast("Deleted!", "ok");
      await loadPatches();
    } catch (err: unknown) {
      showToast((err as Error).message || "Delete failed", "err");
    }
  }

  if (loading) {
    return (
      <>
        <Navbar />
        <main className="max-w-3xl mx-auto px-4 py-20 text-center text-gray-500">
          Loading...
        </main>
      </>
    );
  }

  // Login screen
  if (!user) {
    return (
      <>
        <Navbar />
        <main className="max-w-sm mx-auto px-4 py-20">
          <h1 className="text-xl font-bold text-gray-200 mb-6 text-center">
            Admin Login
          </h1>
          <form onSubmit={handleLogin} className="space-y-4">
            <input
              type="email"
              placeholder="Email"
              value={email}
              onChange={(e) => setEmail(e.target.value)}
              className="w-full bg-white/5 border border-white/10 rounded-lg px-3 py-2.5 text-sm text-gray-200 outline-none focus:border-[var(--accent)]/50"
            />
            <input
              type="password"
              placeholder="Password"
              value={password}
              onChange={(e) => setPassword(e.target.value)}
              className="w-full bg-white/5 border border-white/10 rounded-lg px-3 py-2.5 text-sm text-gray-200 outline-none focus:border-[var(--accent)]/50"
            />
            {loginError && (
              <p className="text-red-400 text-xs">{loginError}</p>
            )}
            <button
              type="submit"
              className="w-full bg-[var(--accent)] text-black font-bold py-2.5 rounded-lg hover:brightness-110 transition"
            >
              Login
            </button>
          </form>
        </main>
      </>
    );
  }

  // Admin dashboard
  return (
    <>
      <Navbar />

      {/* Toast */}
      {toast && (
        <div
          className={`fixed top-4 right-4 z-50 px-4 py-2.5 rounded-lg text-sm font-medium shadow-lg ${
            toast.type === "ok"
              ? "bg-green-900/80 text-green-300 border border-green-700/30"
              : "bg-red-900/80 text-red-300 border border-red-700/30"
          }`}
        >
          {toast.msg}
        </div>
      )}

      <main className="max-w-3xl mx-auto px-4 py-8">
        <div className="flex justify-between items-center mb-8">
          <h1 className="text-xl font-bold text-gray-200">Admin Panel</h1>
          <button
            onClick={handleLogout}
            className="text-xs text-gray-500 hover:text-white transition"
          >
            Logout
          </button>
        </div>

        {/* Upload / Edit Form */}
        <div className="bg-white/[0.02] border border-white/5 rounded-xl p-5 mb-8">
          <h2 className="text-sm font-bold text-gray-300 mb-4">
            {editingId ? "✏️ Edit Patch" : "📦 Upload New Patch"}
          </h2>

          <form onSubmit={handleSubmit} className="space-y-3">
            <div className="grid grid-cols-1 sm:grid-cols-2 gap-3">
              <div>
                <label className="text-[10px] text-gray-500 uppercase tracking-wider">
                  Title *
                </label>
                <input
                  value={title}
                  onChange={(e) => {
                    setTitle(e.target.value);
                    if (!editingId) setSlug(slugify(e.target.value));
                  }}
                  className="w-full bg-white/5 border border-white/10 rounded-lg px-3 py-2 text-sm text-gray-200 outline-none focus:border-[var(--accent)]/50 mt-1"
                  placeholder="Uncensored Restoration Patch"
                />
              </div>
              <div>
                <label className="text-[10px] text-gray-500 uppercase tracking-wider">
                  Slug (auto)
                </label>
                <input
                  value={slug}
                  onChange={(e) => setSlug(e.target.value)}
                  className="w-full bg-white/5 border border-white/10 rounded-lg px-3 py-2 text-sm text-gray-400 outline-none focus:border-[var(--accent)]/50 mt-1"
                  placeholder="uncensored-restoration-patch"
                />
              </div>
            </div>

            <div className="grid grid-cols-1 sm:grid-cols-2 gap-3">
              <div>
                <label className="text-[10px] text-gray-500 uppercase tracking-wider">
                  Game Name *
                </label>
                <input
                  value={gameName}
                  onChange={(e) => setGameName(e.target.value)}
                  className="w-full bg-white/5 border border-white/10 rounded-lg px-3 py-2 text-sm text-gray-200 outline-none focus:border-[var(--accent)]/50 mt-1"
                  placeholder="Shadow Hearts: Covenant"
                />
              </div>
              <div>
                <label className="text-[10px] text-gray-500 uppercase tracking-wider">
                  Version *
                </label>
                <input
                  value={version}
                  onChange={(e) => setVersion(e.target.value)}
                  className="w-full bg-white/5 border border-white/10 rounded-lg px-3 py-2 text-sm text-gray-200 outline-none focus:border-[var(--accent)]/50 mt-1"
                  placeholder="2.1.0"
                />
              </div>
            </div>

            <div>
              <label className="text-[10px] text-gray-500 uppercase tracking-wider">
                Description *
              </label>
              <textarea
                value={description}
                onChange={(e) => setDescription(e.target.value)}
                rows={4}
                className="w-full bg-white/5 border border-white/10 rounded-lg px-3 py-2 text-sm text-gray-200 outline-none focus:border-[var(--accent)]/50 mt-1 resize-none"
                placeholder="Describe what this patch does..."
              />
            </div>

            <div>
              <label className="text-[10px] text-gray-500 uppercase tracking-wider">
                Download URL * (Mega / GDrive / MediaFire link)
              </label>
              <input
                value={downloadUrl}
                onChange={(e) => setDownloadUrl(e.target.value)}
                className="w-full bg-white/5 border border-white/10 rounded-lg px-3 py-2 text-sm text-gray-200 outline-none focus:border-[var(--accent)]/50 mt-1"
                placeholder="https://mega.nz/file/..."
              />
            </div>

            <div className="grid grid-cols-1 sm:grid-cols-2 gap-3">
              <div>
                <label className="text-[10px] text-gray-500 uppercase tracking-wider">
                  Tags (comma separated)
                </label>
                <input
                  value={tagsInput}
                  onChange={(e) => setTagsInput(e.target.value)}
                  className="w-full bg-white/5 border border-white/10 rounded-lg px-3 py-2 text-sm text-gray-200 outline-none focus:border-[var(--accent)]/50 mt-1"
                  placeholder="RPG, PS2, Restoration"
                />
              </div>
              <div>
                <label className="text-[10px] text-gray-500 uppercase tracking-wider">
                  File Size (type it)
                </label>
                <input
                  value={fileSize}
                  onChange={(e) => setFileSize(e.target.value)}
                  className="w-full bg-white/5 border border-white/10 rounded-lg px-3 py-2 text-sm text-gray-200 outline-none focus:border-[var(--accent)]/50 mt-1"
                  placeholder="245 MB"
                />
              </div>
            </div>

            <div>
              <label className="text-[10px] text-gray-500 uppercase tracking-wider">
                Thumbnail Image {editingId ? "(leave empty to keep current)" : ""}
              </label>
              <input
                type="file"
                accept="image/jpeg,image/png,image/webp"
                onChange={(e) => setThumbFile(e.target.files?.[0] || null)}
                className="w-full bg-white/5 border border-white/10 rounded-lg px-3 py-2 text-sm text-gray-400 outline-none mt-1 file:mr-3 file:bg-white/10 file:border-0 file:text-gray-300 file:px-3 file:py-1 file:rounded file:text-xs file:cursor-pointer"
              />
            </div>

            <div className="flex gap-3 pt-2">
              <button
                type="submit"
                disabled={submitting}
                className={`px-5 py-2.5 rounded-lg text-sm font-bold transition ${
                  submitting
                    ? "bg-gray-700 text-gray-400"
                    : "bg-[var(--accent)] text-black hover:brightness-110"
                }`}
              >
                {submitting
                  ? "Saving..."
                  : editingId
                  ? "Save Changes"
                  : "Upload Patch"}
              </button>
              {editingId && (
                <button
                  type="button"
                  onClick={resetForm}
                  className="px-5 py-2.5 rounded-lg text-sm text-gray-400 hover:text-white bg-white/5 transition"
                >
                  Cancel
                </button>
              )}
            </div>
          </form>
        </div>

        {/* Patches List */}
        <div>
          <h2 className="text-sm font-bold text-gray-300 mb-3">
            My Patches ({patches.length})
          </h2>
          {patches.length === 0 && (
            <p className="text-gray-600 text-sm">
              No patches yet. Upload your first one above.
            </p>
          )}
          <div className="space-y-2">
            {patches.map((p) => (
              <div
                key={p.$id}
                className="flex items-center justify-between bg-white/[0.02] border border-white/5 rounded-lg px-4 py-3"
              >
                <div className="flex-1 min-w-0">
                  <div className="text-sm font-medium text-gray-200 truncate">
                    {p.title}
                  </div>
                  <div className="text-[11px] text-gray-500">
                    {p.gameName} · v{p.version} · ⬇ {p.downloads}
                    {p.tags && p.tags.length > 0 && (
                      <span className="ml-2">
                        {p.tags.map((t) => `#${t}`).join(" ")}
                      </span>
                    )}
                  </div>
                </div>
                <div className="flex gap-2 ml-3">
                  <button
                    onClick={() => startEdit(p)}
                    className="text-xs px-2.5 py-1 rounded bg-white/5 text-gray-400 hover:text-white transition"
                  >
                    Edit
                  </button>
                  <button
                    onClick={() => handleDelete(p)}
                    className="text-xs px-2.5 py-1 rounded bg-red-900/20 text-red-400 hover:bg-red-900/40 transition"
                  >
                    Delete
                  </button>
                </div>
              </div>
            ))}
          </div>
        </div>
      </main>
    </>
  );
}
'@ | Set-Content -Path "app/admin/page.tsx" -Encoding UTF8

# ============================================================
# next.config.ts (overwrite for standalone)
# ============================================================
@'
import type { NextConfig } from "next";

const nextConfig: NextConfig = {
  output: "standalone",
  images: {
    remotePatterns: [
      {
        protocol: "https",
        hostname: "fra.cloud.appwrite.io",
      },
    ],
  },
};

export default nextConfig;
'@ | Set-Content -Path "next.config.ts" -Encoding UTF8

Write-Host ""
Write-Host "Done! All files created." -ForegroundColor Green
Write-Host ""
Write-Host "Files created:" -ForegroundColor Yellow
Write-Host "  lib/appwrite.ts"
Write-Host "  app/layout.tsx"
Write-Host "  app/globals.css"
Write-Host "  app/page.tsx              (Homepage)"
Write-Host "  app/patch/[slug]/page.tsx (Detail page)"
Write-Host "  app/admin/page.tsx        (Admin panel)"
Write-Host "  components/Navbar.tsx"
Write-Host "  components/PatchCard.tsx"
Write-Host "  components/TagFilter.tsx"
Write-Host "  next.config.ts"
Write-Host ""
Write-Host "Next steps:" -ForegroundColor Cyan
Write-Host "  1. Run: npm run dev"
Write-Host "  2. Open: http://localhost:3000"
Write-Host "  3. Test: http://localhost:3000/admin"
Write-Host ""
