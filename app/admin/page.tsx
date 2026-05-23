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
  AuthenticationFactor,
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
  $createdAt?: string;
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

  // MFA state
  const [mfaRequired, setMfaRequired] = useState(false);
  const [mfaCode, setMfaCode] = useState("");
  const [challengeId, setChallengeId] = useState("");
  const [mfaError, setMfaError] = useState("");

  const [patches, setPatches] = useState<Patch[]>([]);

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

      // Try to get user - if MFA is enabled this will fail
      try {
        const u = await account.get();
        setUser(u);
        await loadPatches();
      } catch (mfaErr: unknown) {
        const errMsg = (mfaErr as Error).message || "";
        if (
          errMsg.toLowerCase().includes("more factors") ||
          errMsg.toLowerCase().includes("mfa") ||
          errMsg.toLowerCase().includes("unauthorized")
        ) {
          // MFA is required - create a TOTP challenge
          try {
            const challenge = await account.createMfaChallenge(AuthenticationFactor.Totp);
            setChallengeId(challenge.$id);
            setMfaRequired(true);
          } catch (challengeErr: unknown) {
            setLoginError(
              "MFA challenge failed: " +
                ((challengeErr as Error).message || "Unknown error")
            );
          }
        } else {
          setLoginError(errMsg || "Login failed");
        }
      }
    } catch (err: unknown) {
      setLoginError((err as Error).message || "Login failed");
    }
  }

  async function handleMfaVerify(e: React.FormEvent) {
    e.preventDefault();
    setMfaError("");
    if (!mfaCode || mfaCode.length < 6) {
      setMfaError("Enter your 6-digit code");
      return;
    }
    try {
      await account.updateMfaChallenge(challengeId, mfaCode);
      const u = await account.get();
      setUser(u);
      setMfaRequired(false);
      setMfaCode("");
      setChallengeId("");
      await loadPatches();
    } catch (err: unknown) {
      setMfaError((err as Error).message || "Invalid code. Try again.");
    }
  }

  async function handleLogout() {
    await account.deleteSession("current");
    setUser(null);
    setPatches([]);
    setMfaRequired(false);
    setMfaCode("");
    setChallengeId("");
  }

  async function loadPatches() {
    try {
      const res = await database.listDocuments(DATABASE_ID, PATCHES_COL, [
        Query.orderDesc("$createdAt"),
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

      if (thumbFile) {
        const uploaded = await storage.createFile(THUMB_BUCKET, ID.unique(), thumbFile);
        thumbnailId = uploaded.$id;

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

  // MFA verification screen
  if (mfaRequired && !user) {
    return (
      <>
        <Navbar />
        <main className="max-w-sm mx-auto px-4 py-20">
          <h1 className="text-xl font-bold text-gray-200 mb-2 text-center">
            Two-Factor Authentication
          </h1>
          <p className="text-gray-500 text-sm text-center mb-6">
            Enter the 6-digit code from your authenticator app
          </p>
          <form onSubmit={handleMfaVerify} className="space-y-4">
            <input
              type="text"
              inputMode="numeric"
              maxLength={6}
              placeholder="000000"
              value={mfaCode}
              onChange={(e) => setMfaCode(e.target.value.replace(/\D/g, ""))}
              className="w-full bg-white/5 border border-white/10 rounded-lg px-3 py-3 text-2xl text-center text-gray-200 outline-none focus:border-[var(--accent)]/50 tracking-[0.5em] font-mono"
              autoFocus
            />
            {mfaError && (
              <p className="text-red-400 text-xs text-center">{mfaError}</p>
            )}
            <button
              type="submit"
              className="w-full bg-[var(--accent)] text-black font-bold py-2.5 rounded-lg hover:brightness-110 transition"
            >
              Verify
            </button>
            <button
              type="button"
              onClick={() => {
                setMfaRequired(false);
                setMfaCode("");
                setChallengeId("");
                handleLogout();
              }}
              className="w-full text-gray-500 text-xs hover:text-white transition py-2"
            >
              Cancel and go back
            </button>
          </form>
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

        <div className="bg-white/[0.02] border border-white/5 rounded-xl p-5 mb-8">
          <h2 className="text-sm font-bold text-gray-300 mb-4">
            {editingId ? "Edit Patch" : "Upload New Patch"}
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
                <div className="flex items-center gap-3 flex-1 min-w-0">
                  <div
                    className="w-12 h-12 rounded-lg flex-shrink-0 bg-cover bg-center bg-white/5"
                    style={
                      p.thumbnailId
                        ? { backgroundImage: `url(${storage.getFileView(THUMB_BUCKET, p.thumbnailId).toString()})` }
                        : {}
                    }
                  />
                  <div className="min-w-0">
                    <div className="text-sm font-medium text-gray-200 truncate">
                      {p.title}
                    </div>
                    <div className="text-[11px] text-gray-500">
                      {p.gameName} | v{p.version} | {p.downloads} DLs
                      {p.tags && p.tags.length > 0 && (
                        <span className="ml-2">
                          {p.tags.map((t) => `#${t}`).join(" ")}
                        </span>
                      )}
                    </div>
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