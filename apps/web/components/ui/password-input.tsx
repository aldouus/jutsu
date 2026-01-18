"use client";

import { EyeIcon, EyeOffIcon } from "lucide-react";
import { forwardRef, useState } from "react";
import {
  type PasswordStrength,
  usePasswordStrength,
} from "@/hooks/use-password-strength";
import { cn } from "@/lib/utils";
import { Button } from "./button";
import { Input, type InputProps } from "./input";
import { Progress } from "./progress";

interface PasswordInputProps extends Omit<InputProps, "type"> {
  showStrength?: boolean;
}

const strengthColors: Record<PasswordStrength, string> = {
  weak: "bg-red-500",
  fair: "bg-orange-500",
  good: "bg-yellow-500",
  strong: "bg-green-500",
};

const PasswordInput = forwardRef<HTMLInputElement, PasswordInputProps>(
  function PasswordInput({ className, showStrength = false, ...props }, ref) {
    const [showPassword, setShowPassword] = useState(false);
    const [password, setPassword] = useState("");

    const strengthResult = usePasswordStrength(showStrength ? password : "");

    const handleChange = (e: { target: { value: string } }) => {
      setPassword(e.target.value);
    };

    return (
      <div className="flex w-full flex-col gap-1.5">
        <div className="relative">
          <Input
            ref={ref}
            type={showPassword ? "text" : "password"}
            className={cn("pr-10", className)}
            {...props}
            onChange={handleChange}
          />
          <Button
            type="button"
            variant="ghost"
            size="icon-xs"
            className="-translate-y-1/2 absolute top-1/2 right-2 text-muted-foreground hover:text-foreground"
            onClick={() => setShowPassword(!showPassword)}
            tabIndex={-1}
          >
            {showPassword ? (
              <EyeOffIcon className="size-4" />
            ) : (
              <EyeIcon className="size-4" />
            )}
          </Button>
        </div>
        {showStrength && password && strengthResult && (
          <div className="flex items-center gap-2">
            <div className="h-1.5 flex-1 overflow-hidden rounded-full bg-muted">
              <Progress value={strengthResult.score} />
            </div>
            <span
              className={cn(
                "text-xs",
                strengthResult.strength === "weak",
                strengthResult.strength === "fair",
                strengthResult.strength === "good",
                strengthResult.strength === "strong",
              )}
            >
              {strengthResult.label}
            </span>
          </div>
        )}
      </div>
    );
  },
);

export { PasswordInput, type PasswordStrength };
