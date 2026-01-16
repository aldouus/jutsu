# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Commands

### Development
- `pnpm dev` - Start development server on http://localhost:3000
- `pnpm build` - Build production bundle
- `pnpm start` - Start production server

### Code Quality
- `pnpm lint` - Run Biome linter checks
- `pnpm format` - Format code with Biome

## Architecture

### Tech Stack
- **Framework**: Next.js 16 (App Router) with React 19 and React Compiler & cacheComponents enabled
- **Styling**: Tailwind CSS 4 with CSS variables for theming
- **UI Components**: Base UI Components (headless) + custom UI layer
- **Auth**: jose (JWT) and middleware - JWT handled by the backend
- **Effects/Functional**: Effect library
- **Linting**: Biome (with Next.js and React domains enabled)

### Project Structure
- `app/` - Next.js App Router pages and layouts
- `components/ui/` - Reusable UI components built on Base UI Components
- `lib/` - Shared utilities and libraries

### UI Component System
Components use Base UI Components as headless primitives with custom styling:
- Built with `useRender` hook and `mergeProps` for composition
- Styled using `class-variance-authority` (cva) for variant management
- Tailwind CSS with design tokens and CSS variables
- Components follow a consistent pattern: headless primitive → styled variant → exported component

### Styling Conventions
- Tailwind CSS 4 with PostCSS
- Design system uses CSS variables for theming (neutral base color)
- Geist Sans and Geist Mono fonts loaded via next/font
- Dark mode support using Tailwind's dark: variant

### Path Aliases
- `@/*` - Root directory
- `@/components` - Components directory
- `@/lib` - Library directory
- `@/lib/utils` - Utility functions
- `@/hooks` - Custom hooks

### Configuration Notes
- TypeScript configured with strict mode and React JSX transform
- Biome handles both linting and formatting (no ESLint/Prettier)
- Next.js React Compiler is enabled for automatic optimization
- Component registry available from COSS UI (@coss registry)

### Effect Library Usage
This project uses the Effect library for functional programming patterns. Always use Effect idiomatically:
- Use `Effect.all` instead of `Promise.all`
- Use `Effect.promise` instead of `new Promise`
- Prefer Effect's error handling and concurrency primitives
- Follow Effect patterns for async operations, error handling, and composition
- Reference the official documentation: https://effect.website/docs

## Code Style

Add comments sparingly. Focus on why something is done, especially for complex logic, rather than what is done. Only add high-value comments if necessary for clarity or if requested. Do not edit comments separate from the code being changed. Never use comments to communicate changes or describe work being done. Never use emojis.

Write simple, clean, maintainable, production-ready code. When helping with issues, provide causes and steps to find a solution rather than full solutions unless specifically asked.
