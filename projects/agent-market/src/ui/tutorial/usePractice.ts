"use client";
import { useCallback, useEffect, useState } from "react";
import {
  initialPractice,
  restorePractice,
  transitionPractice,
  tutorialKey,
  type Practice,
  type PracticeAction,
} from "./model";

export function usePractice(userId: string | undefined) {
  const [record, setRecord] = useState<{
    userId: string;
    progress: Practice;
  } | null>(null);
  const [storageError, setStorageError] = useState(false);
  useEffect(() => {
    setStorageError(false);
    if (!userId) {
      setRecord(null);
      return;
    }
    let progress = initialPractice();
    try {
      progress = restorePractice(localStorage.getItem(tutorialKey(userId)));
    } catch {
      setStorageError(true);
    }
    setRecord({ userId, progress });
  }, [userId]);
  // Save only a record loaded for the currently signed-in account.
  useEffect(() => {
    if (!record || record.userId !== userId) return;
    try {
      localStorage.setItem(
        tutorialKey(record.userId),
        JSON.stringify(record.progress),
      );
    } catch {
      setStorageError(true);
    }
  }, [record, userId]);
  const dispatch = useCallback(
    (action: PracticeAction) =>
      setRecord((current) => {
        if (!current || current.userId !== userId) return current;
        return {
          ...current,
          progress: transitionPractice(current.progress, action),
        };
      }),
    [userId],
  );
  return {
    progress: record?.userId === userId ? (record?.progress ?? null) : null,
    dispatch,
    storageError,
  };
}
