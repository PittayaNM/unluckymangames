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
        Query.orderDesc("$createdAt"),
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
            Collection of patches, translations, and mods. Free to
            download
          </p>
        </div>

        {/* Search */}
        <div className="flex items-center gap-2 bg-white/[0.03] border border-white/5 rounded-lg px-3 py-2.5 mb-3 animate-fade-up">
          <span className="text-gray-500 text-sm"></span>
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
              Ã—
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
          <span></span>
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
            <div className="text-4xl mb-3">404</div>
            <p>No patches found.</p>
          </div>
        )}

        {/* Footer */}
        <footer className="mt-16 pt-4 border-t border-white/5 text-center text-[10px] text-gray-700">
          UnluckyManGames {new Date().getFullYear()}   Original game files not included.
        </footer>
      </main>
    </>
  );
}
