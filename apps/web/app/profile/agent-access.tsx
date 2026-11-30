"use client";

import { useActionState } from "react";
import { createAccessTokenAction, revokeAccessTokenAction } from "./actions";

type Token = {
  id: string;
  label: string;
  createdAt: string;
  lastUsedAt: string | null;
};

export function AgentAccess({ tokens }: { tokens: Token[] }) {
  const [state, formAction, pending] = useActionState(
    async (_state: { token?: string; error?: string } | null, formData: FormData) => {
      return (await createAccessTokenAction(formData)) ?? null;
    },
    null,
  );
  return (
    <section className="mt-8 rounded-3xl border border-stone-200 px-6 py-8 sm:px-8 dark:border-stone-800">
      <h2 className="font-serif text-2xl font-semibold tracking-tight">Agent access</h2>
      <p className="mt-1 text-sm text-stone-500">
        A token lets Cursor, Claude, and other MCP clients use your trips. Point them at{" "}
        <span className="font-mono text-stone-700 dark:text-stone-300">/api/mcp</span> on this site and send the token
        as a bearer token.
      </p>

      <form action={formAction} className="mt-5 flex flex-wrap items-end gap-3">
        <label className="grid gap-1.5 text-sm">
          <span className="font-medium">Name</span>
          <input
            name="label"
            placeholder="Cursor"
            maxLength={40}
            className="rounded-lg border border-stone-300 bg-transparent px-3 py-2 outline-none placeholder:text-stone-400 focus:border-stone-900 dark:border-stone-700 dark:focus:border-stone-100"
          />
        </label>
        <button
          type="submit"
          disabled={pending}
          className="rounded-lg bg-stamp px-4 py-2.5 text-sm font-medium text-white shadow-sm hover:bg-stamp-strong disabled:opacity-60 dark:text-stone-950"
        >
          {pending ? "Creating" : "Create a token"}
        </button>
      </form>
      {state?.error ? <p className="mt-3 text-sm text-red-600">{state.error}</p> : null}
      {state?.token ? (
        <div className="mt-4 rounded-xl bg-stone-50 p-4 dark:bg-stone-900">
          <p className="text-sm font-medium">Copy this token now. It stays hidden after you leave this page.</p>
          <input
            readOnly
            value={state.token}
            aria-label="Access token"
            className="mt-2 w-full rounded-lg border border-stone-300 bg-transparent px-3 py-2 font-mono text-sm outline-none dark:border-stone-700"
            onFocus={(event) => event.currentTarget.select()}
          />
        </div>
      ) : null}

      {tokens.length > 0 ? (
        <ul className="mt-6 divide-y divide-stone-200 border-y border-stone-200 dark:divide-stone-800 dark:border-stone-800">
          {tokens.map((token) => (
            <li key={token.id} className="flex items-center justify-between gap-3 py-3">
              <span className="min-w-0">
                <span className="block truncate text-sm font-medium">{token.label}</span>
                <span className="block text-xs text-stone-500">
                  Created {token.createdAt}
                  {token.lastUsedAt ? ` · Last used ${token.lastUsedAt}` : ""}
                </span>
              </span>
              <form action={revokeAccessTokenAction}>
                <input type="hidden" name="tokenId" value={token.id} />
                <button type="submit" className="text-sm text-stone-500 hover:text-red-700">
                  Revoke
                </button>
              </form>
            </li>
          ))}
        </ul>
      ) : null}
    </section>
  );
}
