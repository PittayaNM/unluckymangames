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
