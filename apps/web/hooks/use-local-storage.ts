"use client";

import { useCallback, useEffect, useState, useSyncExternalStore } from "react";

function dispatchStorageEvent(key: string, newValue: string | null) {
  window.dispatchEvent(new StorageEvent("storage", { key, newValue }));
}

function getStorageItem(key: string): string | null {
  if (typeof window === "undefined") return null;
  return window.localStorage.getItem(key);
}

function setStorageItem(key: string, value: string) {
  window.localStorage.setItem(key, value);
  dispatchStorageEvent(key, value);
}

function _removeStorageItem(key: string) {
  window.localStorage.removeItem(key);
  dispatchStorageEvent(key, null);
}

function useStorageSubscription(key: string) {
  const subscribe = useCallback(
    (callback: () => void) => {
      const handleStorage = (e: StorageEvent) => {
        if (e.key === key || e.key === null) {
          callback();
        }
      };
      window.addEventListener("storage", handleStorage);
      return () => window.removeEventListener("storage", handleStorage);
    },
    [key],
  );

  const getSnapshot = useCallback(() => getStorageItem(key), [key]);
  const getServerSnapshot = useCallback(() => null, []);

  return useSyncExternalStore(subscribe, getSnapshot, getServerSnapshot);
}

export function useLocalStorage<T>(
  key: string,
  initialValue: T,
): [T, (value: T | ((prev: T) => T)) => void] {
  const storedValue = useStorageSubscription(key);

  const [value, setValueState] = useState<T>(() => {
    if (storedValue !== null) {
      try {
        return JSON.parse(storedValue) as T;
      } catch {
        return initialValue;
      }
    }
    return initialValue;
  });

  useEffect(() => {
    if (storedValue !== null) {
      try {
        setValueState(JSON.parse(storedValue) as T);
      } catch {
        setValueState(initialValue);
      }
    } else {
      setValueState(initialValue);
    }
  }, [storedValue, initialValue]);

  const setValue = useCallback(
    (newValue: T | ((prev: T) => T)) => {
      setValueState((prev) => {
        const resolvedValue =
          typeof newValue === "function"
            ? (newValue as (prev: T) => T)(prev)
            : newValue;
        setStorageItem(key, JSON.stringify(resolvedValue));
        return resolvedValue;
      });
    },
    [key],
  );

  return [value, setValue];
}
