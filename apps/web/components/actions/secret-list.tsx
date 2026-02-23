"use client";

import { useState } from "react";
import { PlusIcon, TrashIcon } from "lucide-react";
import {
  createSecretAction,
  deleteSecretAction,
} from "@/lib/dal/repos/actions-server-actions";

interface Secret {
  id: string;
  name: string;
  inserted_at: string;
}

interface SecretListProps {
  secrets: Secret[];
  ownerType: string;
  ownerId?: string;
}

export function SecretList({
  secrets: initialSecrets,
  ownerType,
  ownerId,
}: SecretListProps) {
  const [secrets, setSecrets] = useState(initialSecrets);
  const [showForm, setShowForm] = useState(false);
  const [name, setName] = useState("");
  const [value, setValue] = useState("");

  const handleCreate = async () => {
    if (!name || !value) return;
    const result = await createSecretAction({
      name: name.toUpperCase(),
      value,
      owner_type: ownerType,
      owner_id: ownerId,
    });
    if (result.success) {
      setSecrets((prev) => [
        ...prev,
        {
          id: crypto.randomUUID(),
          name: name.toUpperCase(),
          inserted_at: new Date().toISOString(),
        },
      ]);
      setName("");
      setValue("");
      setShowForm(false);
    }
  };

  const handleDelete = async (secretName: string) => {
    const result = await deleteSecretAction(secretName, {
      owner_type: ownerType,
      owner_id: ownerId,
    });
    if (result.success) {
      setSecrets((prev) => prev.filter((s) => s.name !== secretName));
    }
  };

  return (
    <div>
      <div className="mb-3 flex items-center justify-between">
        <h3 className="text-sm font-semibold text-neutral-900 dark:text-neutral-100">
          Secrets
        </h3>
        <button
          type="button"
          onClick={() => setShowForm(!showForm)}
          className="flex items-center gap-1 rounded-md bg-neutral-900 px-2.5 py-1 text-xs font-medium text-white transition-colors hover:bg-neutral-800 dark:bg-neutral-100 dark:text-neutral-900 dark:hover:bg-neutral-200"
        >
          <PlusIcon size={12} />
          New secret
        </button>
      </div>

      {showForm && (
        <div className="mb-3 space-y-2 rounded-lg border border-neutral-200 p-3 dark:border-neutral-800">
          <input
            type="text"
            value={name}
            onChange={(e) => setName(e.target.value)}
            placeholder="SECRET_NAME"
            className="w-full rounded border border-neutral-300 bg-transparent px-2.5 py-1.5 text-sm dark:border-neutral-700"
          />
          <input
            type="password"
            value={value}
            onChange={(e) => setValue(e.target.value)}
            placeholder="Secret value"
            className="w-full rounded border border-neutral-300 bg-transparent px-2.5 py-1.5 text-sm dark:border-neutral-700"
          />
          <div className="flex justify-end gap-2">
            <button
              type="button"
              onClick={() => setShowForm(false)}
              className="rounded px-3 py-1 text-xs text-neutral-500 hover:text-neutral-700"
            >
              Cancel
            </button>
            <button
              type="button"
              onClick={handleCreate}
              className="rounded bg-neutral-900 px-3 py-1 text-xs text-white hover:bg-neutral-800 dark:bg-neutral-100 dark:text-neutral-900"
            >
              Add
            </button>
          </div>
        </div>
      )}

      {secrets.length === 0 ? (
        <p className="py-4 text-center text-sm text-neutral-500">
          No secrets configured
        </p>
      ) : (
        <div className="divide-y divide-neutral-200 rounded-lg border border-neutral-200 dark:divide-neutral-800 dark:border-neutral-800">
          {secrets.map((secret) => (
            <div
              key={secret.id}
              className="flex items-center justify-between px-4 py-2.5"
            >
              <code className="text-sm font-medium text-neutral-900 dark:text-neutral-100">
                {secret.name}
              </code>
              <button
                type="button"
                onClick={() => handleDelete(secret.name)}
                className="rounded p-1 text-neutral-400 transition-colors hover:bg-red-50 hover:text-red-500 dark:hover:bg-red-950"
              >
                <TrashIcon size={14} />
              </button>
            </div>
          ))}
        </div>
      )}
    </div>
  );
}
