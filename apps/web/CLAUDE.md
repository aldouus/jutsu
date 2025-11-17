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

### Database
- `tsx lib/db/[script].ts` - Run database scripts using tsx

## Architecture

### Tech Stack
- **Framework**: Next.js 16 (App Router) with React 19 and React Compiler enabled
- **Styling**: Tailwind CSS 4 with CSS variables for theming
- **UI Components**: Base UI Components (headless) + custom UI layer
- **Database**: PostgreSQL with Drizzle ORM
- **Auth**: better-auth library
- **Effects/Functional**: Effect library
- **Linting**: Biome (with Next.js and React domains enabled)

### Project Structure
- `app/` - Next.js App Router pages and layouts
- `components/ui/` - Reusable UI components built on Base UI Components
- `lib/db/` - Database schema and connection configuration
- `lib/` - Shared utilities and libraries

### UI Component System
Components use Base UI Components as headless primitives with custom styling:
- Built with `useRender` hook and `mergeProps` for composition
- Styled using `class-variance-authority` (cva) for variant management
- Tailwind CSS with design tokens and CSS variables
- Components follow a consistent pattern: headless primitive → styled variant → exported component

### Database Layer
- Drizzle ORM with PostgreSQL connection (SSL enabled)
- Schema defined in `lib/db/schema.ts`
- Connection configuration in `lib/db/index.ts` using `DATABASE_URL` environment variable
- Database scripts should use `tsx` for execution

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
