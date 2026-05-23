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
