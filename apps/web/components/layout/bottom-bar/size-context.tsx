"use client";

import {
  createContext,
  type ReactNode,
  useCallback,
  useContext,
  useEffect,
  useState,
} from "react";

interface BottomBarSizeContextValue {
  compact: boolean;
  setCompact: (compact: boolean) => void;
}

const BottomBarSizeContext = createContext<BottomBarSizeContextValue>({
  compact: false,
  setCompact: () => {},
});

interface BottomBarSizeProviderProps {
  children: ReactNode;
}

export function BottomBarSizeProvider({
  children,
}: BottomBarSizeProviderProps) {
  const [compact, setCompactState] = useState(false);
  const [manualOverride, setManualOverride] = useState<boolean | null>(null);

  useEffect(() => {
    const mql = window.matchMedia("(max-width: 767px)");
    const handleChange = (e: MediaQueryListEvent | MediaQueryList) => {
      if (manualOverride === null) {
        setCompactState(e.matches);
      }
    };
    handleChange(mql);
    mql.addEventListener("change", handleChange);
    return () => mql.removeEventListener("change", handleChange);
  }, [manualOverride]);

  const setCompact = useCallback((value: boolean) => {
    setManualOverride(value);
    setCompactState(value);
  }, []);

  return (
    <BottomBarSizeContext.Provider value={{ compact, setCompact }}>
      {children}
    </BottomBarSizeContext.Provider>
  );
}

export function useBottomBarCompact(): boolean {
  return useContext(BottomBarSizeContext).compact;
}

export function useSetBottomBarCompact(): (compact: boolean) => void {
  return useContext(BottomBarSizeContext).setCompact;
}
