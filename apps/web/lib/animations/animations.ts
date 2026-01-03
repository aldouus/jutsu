import type { MotionProps } from "motion/react";
import { easeOut } from "./easings";

////////////////////////////////////////////////////////////////////////////////
// Spring
////////////////////////////////////////////////////////////////////////////////

export const springInFromBottom: MotionProps = {
  initial: { y: "100%" },
  animate: { y: 0 },
  transition: {
    type: "spring",
    duration: 0.4,
    ease: easeOut.expo,
  },
};

export const springOutToBottom: MotionProps = {
  initial: { y: 0 },
  animate: { y: "100%" },
  transition: {
    type: "spring",
    duration: 0.4,
    ease: easeOut.expo,
  },
};

export const springInFromTop: MotionProps = {
  initial: { y: "-100%" },
  animate: { y: 0 },
  transition: {
    type: "spring",
    duration: 0.4,
    ease: easeOut.expo,
  },
};

export const springOutToTop: MotionProps = {
  initial: { y: 0 },
  animate: { y: "-100%" },
  transition: {
    type: "spring",
    duration: 0.4,
    ease: easeOut.expo,
  },
};
