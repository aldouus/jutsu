"use client";

import { RunStatusBadge } from "./run-status-badge";

interface Task {
  id: string;
  job_id: string;
  name: string;
  status: string;
  needs: string[];
}

interface JobGraphProps {
  tasks: Task[];
  selectedTaskId: string | null;
  onSelectTask: (taskId: string) => void;
}

export function JobGraph({
  tasks,
  selectedTaskId,
  onSelectTask,
}: JobGraphProps) {
  // Group tasks into layers by dependency depth
  const layers = buildLayers(tasks);

  return (
    <div className="flex items-start gap-6 overflow-x-auto pb-2">
      {layers.map((layer, layerIdx) => (
        <div key={layerIdx} className="flex flex-col gap-2">
          {layer.map((task) => {
            const isSelected = selectedTaskId === task.id;
            return (
              <button
                type="button"
                key={task.id}
                onClick={() => onSelectTask(task.id)}
                className={`flex items-center gap-2 rounded-lg border px-3 py-2 text-left text-sm transition-colors ${
                  isSelected
                    ? "border-neutral-900 bg-neutral-50 dark:border-neutral-100 dark:bg-neutral-800"
                    : "border-neutral-200 hover:border-neutral-400 dark:border-neutral-700 dark:hover:border-neutral-500"
                }`}
              >
                <RunStatusBadge status={task.status} size={14} />
                <span className="whitespace-nowrap font-medium text-neutral-900 dark:text-neutral-100">
                  {task.name}
                </span>
              </button>
            );
          })}
          {layerIdx < layers.length - 1 && (
            <div className="absolute right-0 top-1/2 -translate-y-1/2" />
          )}
        </div>
      ))}
    </div>
  );
}

function buildLayers(tasks: Task[]): Task[][] {
  const taskMap = new Map(tasks.map((t) => [t.job_id, t]));
  const layers: Task[][] = [];
  const placed = new Set<string>();

  let remaining = [...tasks];
  let safetyCounter = 0;

  while (remaining.length > 0 && safetyCounter < 20) {
    safetyCounter++;
    const layer: Task[] = [];

    for (const task of remaining) {
      const depsPlaced = task.needs.every((dep) => placed.has(dep));
      if (depsPlaced) {
        layer.push(task);
      }
    }

    if (layer.length === 0) {
      // Circular dependency or missing deps — dump remaining
      layers.push(remaining);
      break;
    }

    for (const t of layer) {
      placed.add(t.job_id);
    }

    layers.push(layer);
    const layerIds = new Set(layer.map((t) => t.id));
    remaining = remaining.filter((t) => !layerIds.has(t.id));
  }

  return layers;
}
