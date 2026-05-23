# Fix: Create the missing [slug] page
# Run from: C:\Users\pitta\unluckymangames

New-Item -ItemType Directory -LiteralPath "app\patch\[slug]" -Force | Out-Null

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
'@ | Set-Content -LiteralPath "app\patch\[slug]\page.tsx"

Write-Host "Fixed! app/patch/[slug]/page.tsx created." -ForegroundColor Green
