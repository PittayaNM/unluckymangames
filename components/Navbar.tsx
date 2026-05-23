"use client";
import Link from "next/link";

export default function Navbar() {
  return (
    <nav className="sticky top-0 z-50 border-b border-white/5 bg-[#09090b]/90 backdrop-blur-md">
      <div className="max-w-5xl mx-auto px-4 py-3 flex justify-between items-center">
        <Link href="/" className="flex items-center gap-2.5">
          <span className="text-2xl"></span>
          <div>
            <div className="font-mono-game text-sm font-bold tracking-tight text-gray-100">
              Unlucky<span className="text-[var(--accent)]">Man</span>Games
            </div>
            <div className="text-[9px] text-gray-600 font-mono tracking-widest uppercase">
              Patches & Mods
            </div>
          </div>
        </Link>
      </div>
    </nav>
  );
}
