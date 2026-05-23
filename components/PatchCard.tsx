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
  $createdAt?: string;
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
    ? storage.getFileView(THUMB_BUCKET, patch.thumbnailId).toString()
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
              ↓ {formatDownloads(patch.downloads)}
              {patch.fileSize && <span className="ml-2">📂 {patch.fileSize} MB </span>}
            </span>
            <span>{timeAgo(patch.$createdAt)}</span>
          </div>
        </div>
      </div>
    </Link>
  );
}
