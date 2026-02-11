import type { Meta, StoryObj } from "@storybook/nextjs";
import { Markdown } from "@/components/ui/markdown";

const meta = {
  title: "Components/UI/Markdown",
  component: Markdown,
} satisfies Meta<typeof Markdown>;

export default meta;
type Story = StoryObj<typeof meta>;

export const Default: Story = {
  args: {
    children: `# Heading 1

## Heading 2

### Heading 3

This is a paragraph with **bold** and *italic* text.

- Item one
- Item two
- Item three

1. First
2. Second
3. Third

> This is a blockquote

Here is some \`inline code\` in a sentence.

[Link text](https://example.com)

---

That's a horizontal rule above.`,
  },
};

export const WithCodeBlock: Story = {
  args: {
    children: `Here is a code block:

\`\`\`ts
function greet(name: string) {
  console.log(\`Hello, \${name}!\`);
}
\`\`\`
`,
  },
};

export const Simple: Story = {
  args: {
    children: "Just a simple paragraph with **bold** text.",
  },
};
