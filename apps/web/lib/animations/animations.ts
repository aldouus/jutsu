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

////////////////////////////////////////////////////////////////////////////////
// Pop
////////////////////////////////////////////////////////////////////////////////

export const popIn: MotionProps = {
  initial: { opacity: 0, scale: 0.8, filter: "blur(4px)" },
  animate: { opacity: 1, scale: 1, filter: "blur(0px)" },
  transition: {
    duration: 0.25,
    ease: easeOut.quart,
  },
};

export const popOut: MotionProps = {
  initial: { opacity: 1, scale: 1, filter: "blur(0px)" },
  animate: { opacity: 0, scale: 0.8, filter: "blur(4px)" },
  transition: {
    duration: 0.2,
    ease: easeOut.cubic,
  },
};

export const popInOut: MotionProps = {
  initial: { opacity: 0, scale: 0.8, filter: "blur(4px)" },
  animate: { opacity: 1, scale: 1, filter: "blur(0px)" },
  exit: { opacity: 0, scale: 0.8, filter: "blur(4px)" },
  transition: {
    duration: 0.25,
    ease: easeOut.quart,
  },
};
