"use client";

import {
  createContext,
  type ReactNode,
  useCallback,
  useContext,
  useMemo,
  useRef,
  useState,
} from "react";

export interface BottomBarSlots {
  left?: ReactNode;
  center?: ReactNode;
  right?: ReactNode;
  panel?: ReactNode;
}

interface BottomBarContextValue {
  slots: BottomBarSlots;
  setLeftItems: (items: ReactNode) => void;
  setCenterItems: (items: ReactNode) => void;
  setRightItems: (items: ReactNode) => void;
  setPanelContent: (content: ReactNode) => void;
  panelOpen: boolean;
  setPanelOpen: (open: boolean) => void;
  openPanel: (content: ReactNode) => void;
  closePanel: () => void;
}

const BottomBarContext = createContext<BottomBarContextValue | undefined>(
  undefined,
);

interface BottomBarProviderProps {
  children: ReactNode;
  defaultOptions?: BottomBarSlots;
}

export function BottomBarProvider({
  children,
  defaultOptions,
}: BottomBarProviderProps) {
  const [overrides, setOverrides] = useState<BottomBarSlots>({});
  const [panelOpen, setPanelOpen] = useState(false);

  // Batch rapid sequential updates (cleanup → setup) into a single state change
  // to prevent double animations during page navigation
  const pendingUpdates = useRef<Partial<BottomBarSlots>>({});
  const flushScheduled = useRef(false);

  const flushPendingUpdates = useCallback(() => {
    const updates = pendingUpdates.current;
    if (Object.keys(updates).length > 0) {
      setOverrides((prev) => ({ ...prev, ...updates }));
      pendingUpdates.current = {};
    }
    flushScheduled.current = false;
  }, []);

  const scheduleFlush = useCallback(() => {
    if (!flushScheduled.current) {
      flushScheduled.current = true;
      queueMicrotask(flushPendingUpdates);
    }
  }, [flushPendingUpdates]);

  const slots = useMemo<BottomBarSlots>(
    () => ({
      left: overrides.left ?? defaultOptions?.left,
      center: overrides.center ?? defaultOptions?.center,
      right: overrides.right ?? defaultOptions?.right,
      panel: overrides.panel ?? defaultOptions?.panel,
    }),
    [overrides, defaultOptions],
  );

  const setLeftItems = useCallback(
    (items: ReactNode) => {
      pendingUpdates.current.left = items;
      scheduleFlush();
    },
    [scheduleFlush],
  );

  const setCenterItems = useCallback(
    (items: ReactNode) => {
      pendingUpdates.current.center = items;
      scheduleFlush();
    },
    [scheduleFlush],
  );

  const setRightItems = useCallback(
    (items: ReactNode) => {
      pendingUpdates.current.right = items;
      scheduleFlush();
    },
    [scheduleFlush],
  );

  const setPanelContent = useCallback(
    (content: ReactNode) => {
      pendingUpdates.current.panel = content;
      scheduleFlush();
    },
    [scheduleFlush],
  );

  const openPanel = useCallback(
    (content: ReactNode) => {
      setPanelContent(content);
      setPanelOpen(true);
    },
    [setPanelContent],
  );

  const closePanel = useCallback(() => {
    setPanelOpen(false);
    setPanelContent(null);
  }, [setPanelContent]);

  return (
    <BottomBarContext.Provider
      value={{
        slots,
        setLeftItems,
        setCenterItems,
        setRightItems,
        setPanelContent,
        panelOpen,
        setPanelOpen,
        openPanel,
        closePanel,
      }}
    >
      {children}
    </BottomBarContext.Provider>
  );
}

const noopContext: BottomBarContextValue = {
  slots: {},
  setLeftItems: () => {},
  setCenterItems: () => {},
  setRightItems: () => {},
  setPanelContent: () => {},
  panelOpen: false,
  setPanelOpen: () => {},
  openPanel: () => {},
  closePanel: () => {},
};

export function useBottomBar() {
  const context = useContext(BottomBarContext);
  // Return no-op context during SSR to allow client components to render safely
  if (!context) {
    return noopContext;
  }
  return context;
}
