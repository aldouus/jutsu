"use client";

import {
  createContext,
  type ReactNode,
  useCallback,
  useContext,
  useState,
} from "react";

interface BottomBarSlots {
  left?: ReactNode;
  center?: ReactNode;
  right?: ReactNode;
}

interface BottomBarContextValue {
  slots: BottomBarSlots;
  setLeftItems: (items: ReactNode) => void;
  setCenterItems: (items: ReactNode) => void;
  setRightItems: (items: ReactNode) => void;
}

const BottomBarContext = createContext<BottomBarContextValue | undefined>(
  undefined,
);

export function BottomBarProvider({ children }: { children: ReactNode }) {
  const [slots, setSlots] = useState<BottomBarSlots>({});

  const setLeftItems = useCallback((items: ReactNode) => {
    setSlots((prev) => ({ ...prev, left: items }));
  }, []);

  const setCenterItems = useCallback((items: ReactNode) => {
    setSlots((prev) => ({ ...prev, center: items }));
  }, []);

  const setRightItems = useCallback((items: ReactNode) => {
    setSlots((prev) => ({ ...prev, right: items }));
  }, []);

  return (
    <BottomBarContext.Provider
      value={{ slots, setLeftItems, setCenterItems, setRightItems }}
    >
      {children}
    </BottomBarContext.Provider>
  );
}

export function useBottomBar() {
  const context = useContext(BottomBarContext);
  if (!context) {
    throw new Error("useBottomBar must be used within BottomBarProvider");
  }
  return context;
}
