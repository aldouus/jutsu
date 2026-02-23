"use client";

import { useState, useEffect } from "react";
import { useRouter } from "next/navigation";
import { RunDetail } from "@/components/actions/run-detail";
import { JobGraph } from "@/components/actions/job-graph";
import { StepList } from "@/components/actions/step-list";
import { LogViewer } from "@/components/actions/log-viewer";
import {
  rerunWorkflow,
  cancelWorkflow,
} from "@/lib/dal/repos/actions-server-actions";

interface RunDetailClientProps {
  run: Record<string, unknown>;
  tasks: Record<string, unknown>[];
  owner: string;
  repo: string;
}

export function RunDetailClient({
  run,
  tasks,
  owner,
  repo,
}: RunDetailClientProps) {
  const router = useRouter();
  const [selectedTaskId, setSelectedTaskId] = useState<string | null>(
    tasks.length > 0 ? (tasks[0]!.id as string) : null,
  );
  const [selectedStep, setSelectedStep] = useState<number | null>(null);

  const runData = {
    id: run.id as string,
    workflow_id: run.workflow_id as string,
    run_number: run.run_number as number,
    title: run.title as string | undefined,
    status: run.status as string,
    event: run.event as string,
    ref: run.ref as string | undefined,
    sha: run.sha as string | undefined,
    started_at: run.started_at as string | undefined,
    completed_at: run.completed_at as string | undefined,
    inserted_at: run.inserted_at as string,
  };

  const taskList = tasks.map((t) => ({
    id: t.id as string,
    job_id: t.job_id as string,
    name: t.name as string,
    status: t.status as string,
    needs: (t.needs as string[]) ?? [],
  }));

  const selectedTask = tasks.find((t) => t.id === selectedTaskId);
  const steps = selectedTask
    ? ((selectedTask.steps as Record<string, unknown>[]) ?? []).map((s) => ({
        id: s.id as string,
        step_number: s.step_number as number,
        name: s.name as string,
        status: s.status as string,
        log_index: (s.log_index as number) ?? 0,
        log_length: (s.log_length as number) ?? 0,
        started_at: s.started_at as string | undefined,
        completed_at: s.completed_at as string | undefined,
      }))
    : [];

  const isActive =
    runData.status === "queued" || runData.status === "in_progress";

  useEffect(() => {
    if (!isActive) return;

    const interval = setInterval(() => router.refresh(), 5000);
    return () => clearInterval(interval);
  }, [isActive, router]);

  const selectedStepData = steps.find((s) => s.step_number === selectedStep);
  const scrollToLine = selectedStepData?.log_index;

  const handleRerun = async () => {
    await rerunWorkflow(runData.id);
    router.refresh();
  };

  const handleCancel = async () => {
    await cancelWorkflow(runData.id);
    router.refresh();
  };

  return (
    <div className="space-y-6">
      <RunDetail run={runData} onRerun={handleRerun} onCancel={handleCancel} />

      {taskList.length > 0 && (
        <JobGraph
          tasks={taskList}
          selectedTaskId={selectedTaskId}
          onSelectTask={setSelectedTaskId}
        />
      )}

      {selectedTaskId && (
        <div className="grid gap-6 lg:grid-cols-[300px_1fr]">
          <div>
            <h3 className="mb-3 text-sm font-semibold text-neutral-900 dark:text-neutral-100">
              Steps
            </h3>
            <StepList
              steps={steps}
              selectedStep={selectedStep}
              onSelectStep={setSelectedStep}
            />
          </div>
          <div>
            <h3 className="mb-3 text-sm font-semibold text-neutral-900 dark:text-neutral-100">
              Logs
            </h3>
            <LogViewer
              taskId={selectedTaskId}
              isActive={isActive}
              scrollToLine={scrollToLine}
            />
          </div>
        </div>
      )}
    </div>
  );
}
