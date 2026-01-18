"use client";

import { zxcvbn, zxcvbnOptions } from "@zxcvbn-ts/core";
import * as zxcvbnCommonPackage from "@zxcvbn-ts/language-common";
import * as zxcvbnEnPackage from "@zxcvbn-ts/language-en";
import { useMemo } from "react";

const options = {
  dictionary: {
    ...zxcvbnCommonPackage.dictionary,
    ...zxcvbnEnPackage.dictionary,
  },
  graphs: zxcvbnCommonPackage.adjacencyGraphs,
  translations: zxcvbnEnPackage.translations,
};

zxcvbnOptions.setOptions(options);

export type PasswordStrength = "weak" | "fair" | "good" | "strong";

export interface StrengthResult {
  score: number;
  strength: PasswordStrength;
  label: string;
  feedback: {
    warning: string;
    suggestions: string[];
  };
}

export function calculatePasswordStrength(password: string): StrengthResult {
  if (!password) {
    return {
      score: 0,
      strength: "weak",
      label: "",
      feedback: { warning: "", suggestions: [] },
    };
  }

  const result = zxcvbn(password);

  const strengthMap: Record<
    number,
    { strength: PasswordStrength; label: string }
  > = {
    0: { strength: "weak", label: "Weak" },
    1: { strength: "weak", label: "Weak" },
    2: { strength: "fair", label: "Fair" },
    3: { strength: "good", label: "Good" },
    4: { strength: "strong", label: "Strong" },
  };

  const mapping = strengthMap[result.score] ?? {
    strength: "weak" as const,
    label: "Weak",
  };
  const { strength, label } = mapping;
  const normalizedScore = (result.score / 4) * 100;

  return {
    score: normalizedScore,
    strength,
    label,
    feedback: {
      warning: result.feedback.warning || "",
      suggestions: result.feedback.suggestions || [],
    },
  };
}

export function usePasswordStrength(password: string): StrengthResult | null {
  return useMemo(() => {
    if (!password) return null;
    return calculatePasswordStrength(password);
  }, [password]);
}
