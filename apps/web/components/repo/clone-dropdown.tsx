"use client";

import { Check, ChevronDownIcon, Copy } from "lucide-react";
import { AnimatePresence, motion } from "motion/react";
import { useCallback, useEffect, useRef, useState } from "react";
import { Button } from "@/components/ui/button";
import { Input } from "@/components/ui/input";
import {
  Popover,
  PopoverContent,
  PopoverTrigger,
} from "@/components/ui/popover";
import { easeInOut } from "@/lib/animations/easings";
import { ScrollArea } from "../ui/scroll-area";

interface CloneDropdownProps {
  cloneUrl: string;
}

export function CloneDropdown({ cloneUrl }: CloneDropdownProps) {
  const [copied, setCopied] = useState(false);
  const timeoutRef = useRef<NodeJS.Timeout>(undefined);

  useEffect(() => {
    return () => {
      if (timeoutRef.current) {
        clearTimeout(timeoutRef.current);
      }
    };
  }, []);

  const handleCopy = useCallback(async () => {
    await navigator.clipboard.writeText(cloneUrl);
    setCopied(true);

    if (timeoutRef.current) {
      clearTimeout(timeoutRef.current);
    }

    timeoutRef.current = setTimeout(() => {
      setCopied(false);
    }, 2000);
  }, [cloneUrl]);

  return (
    <Popover>
      <PopoverTrigger
        render={
          <Button variant="default" size="sm">
            Code
            <ChevronDownIcon className="size-4" />
          </Button>
        }
      />
      <PopoverContent align="end" className="rounded-2xl">
        <div className="space-y-3">
          <div className="space-y-1.5">
            <p className="-mb-1 font-medium text-md">Clone with HTTPS</p>
            <p className="text-muted-foreground text-sm">
              Use jj or git to clone this repository.
            </p>
          </div>
          <div className="flex gap-2">
            <Input
              readOnly
              value={cloneUrl}
              className="h-7 max-w-[56ch] font-mono text-xs"
            />
            <Button
              variant="outline"
              size="icon-sm"
              className="active:scale-95"
              onClick={handleCopy}
              aria-label={copied ? "Copied" : "Copy to clipboard"}
            >
              <AnimatePresence mode="wait" initial={false}>
                {copied ? (
                  <motion.span key="check" className="inline-flex">
                    <Check />
                  </motion.span>
                ) : (
                  <motion.span
                    key="copy"
                    initial={{ scale: 0.5, opacity: 0, filter: "blur(4px)" }}
                    animate={{ scale: 1, opacity: 1, filter: "blur(0px)" }}
                    exit={{ scale: 0.5, opacity: 0, filter: "blur(4px)" }}
                    transition={{
                      duration: 0.07,
                      type: "tween",
                      ease: easeInOut.quad,
                    }}
                    className="inline-flex"
                  >
                    <Copy className="size-4" />
                  </motion.span>
                )}
              </AnimatePresence>
            </Button>
          </div>
          <code className="block max-w-[56ch] rounded bg-muted p-2 font-mono text-xs">
            <ScrollArea className="max-w-[56ch]">
              jj git clone {cloneUrl}
            </ScrollArea>
          </code>
        </div>
      </PopoverContent>
    </Popover>
  );
}
