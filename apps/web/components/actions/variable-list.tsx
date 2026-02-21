"use client";

import { useState } from "react";
import { PencilIcon, PlusIcon, TrashIcon } from "lucide-react";
import {
  createVariableAction,
  deleteVariableAction,
  updateVariableAction,
} from "@/lib/dal/repos/actions-server-actions";

interface Variable {
  id: string;
  name: string;
  value: string;
}

interface VariableListProps {
  variables: Variable[];
  ownerType: string;
  ownerId?: string;
}

export function VariableList({
  variables: initialVariables,
  ownerType,
  ownerId,
}: VariableListProps) {
  const [variables, setVariables] = useState(initialVariables);
  const [showForm, setShowForm] = useState(false);
  const [editingName, setEditingName] = useState<string | null>(null);
  const [name, setName] = useState("");
  const [value, setValue] = useState("");

  const handleCreate = async () => {
    if (!name || !value) return;
    const result = await createVariableAction({
      name,
      value,
      owner_type: ownerType,
      owner_id: ownerId,
    });
    if (result.success) {
      setVariables((prev) => [
        ...prev,
        { id: crypto.randomUUID(), name, value },
      ]);
      setName("");
      setValue("");
      setShowForm(false);
    }
  };

  const handleUpdate = async (varName: string, newValue: string) => {
    const result = await updateVariableAction(varName, {
      value: newValue,
      owner_type: ownerType,
      owner_id: ownerId,
    });
    if (result.success) {
      setVariables((prev) =>
        prev.map((v) =>
          v.name === varName ? { ...v, value: newValue } : v,
        ),
      );
      setEditingName(null);
    }
  };

  const handleDelete = async (varName: string) => {
    const result = await deleteVariableAction(varName, {
      owner_type: ownerType,
      owner_id: ownerId,
    });
    if (result.success) {
      setVariables((prev) => prev.filter((v) => v.name !== varName));
    }
  };

  return (
    <div>
      <div className="mb-3 flex items-center justify-between">
        <h3 className="text-sm font-semibold text-neutral-900 dark:text-neutral-100">
          Variables
        </h3>
        <button
          type="button"
          onClick={() => setShowForm(!showForm)}
          className="flex items-center gap-1 rounded-md bg-neutral-900 px-2.5 py-1 text-xs font-medium text-white transition-colors hover:bg-neutral-800 dark:bg-neutral-100 dark:text-neutral-900 dark:hover:bg-neutral-200"
        >
          <PlusIcon size={12} />
          New variable
        </button>
      </div>

      {showForm && (
        <div className="mb-3 space-y-2 rounded-lg border border-neutral-200 p-3 dark:border-neutral-800">
          <input
            type="text"
            value={name}
            onChange={(e) => setName(e.target.value)}
            placeholder="VARIABLE_NAME"
            className="w-full rounded border border-neutral-300 bg-transparent px-2.5 py-1.5 text-sm dark:border-neutral-700"
          />
          <input
            type="text"
            value={value}
            onChange={(e) => setValue(e.target.value)}
            placeholder="Value"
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

      {variables.length === 0 ? (
        <p className="py-4 text-center text-sm text-neutral-500">
          No variables configured
        </p>
      ) : (
        <div className="divide-y divide-neutral-200 rounded-lg border border-neutral-200 dark:divide-neutral-800 dark:border-neutral-800">
          {variables.map((variable) => (
            <div
              key={variable.id}
              className="flex items-center gap-3 px-4 py-2.5"
            >
              <code className="shrink-0 text-sm font-medium text-neutral-900 dark:text-neutral-100">
                {variable.name}
              </code>
              <span className="text-neutral-300 dark:text-neutral-600">=</span>
              {editingName === variable.name ? (
                <input
                  type="text"
                  defaultValue={variable.value}
                  onBlur={(e) =>
                    handleUpdate(variable.name, e.target.value)
                  }
                  onKeyDown={(e) => {
                    if (e.key === "Enter") {
                      handleUpdate(
                        variable.name,
                        (e.target as HTMLInputElement).value,
                      );
                    }
                    if (e.key === "Escape") setEditingName(null);
                  }}
                  className="min-w-0 flex-1 rounded border border-neutral-300 bg-transparent px-2 py-0.5 text-sm dark:border-neutral-700"
                  autoFocus
                />
              ) : (
                <span className="min-w-0 flex-1 truncate text-sm text-neutral-600 dark:text-neutral-400">
                  {variable.value}
                </span>
              )}
              <div className="flex shrink-0 gap-1">
                <button
                  type="button"
                  onClick={() => setEditingName(variable.name)}
                  className="rounded p-1 text-neutral-400 transition-colors hover:text-neutral-600"
                >
                  <PencilIcon size={14} />
                </button>
                <button
                  type="button"
                  onClick={() => handleDelete(variable.name)}
                  className="rounded p-1 text-neutral-400 transition-colors hover:bg-red-50 hover:text-red-500 dark:hover:bg-red-950"
                >
                  <TrashIcon size={14} />
                </button>
              </div>
            </div>
          ))}
        </div>
      )}
    </div>
  );
}
