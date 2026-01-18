import type { Meta, StoryObj } from "@storybook/nextjs";
import { DiffViewer } from "@/components/change/diff-viewer";

const meta = {
  title: "Change/DiffViewer",
  component: DiffViewer,
  parameters: {
    layout: "fullscreen",
  },
} satisfies Meta<typeof DiffViewer>;

export default meta;
type Story = StoryObj<typeof meta>;

const oldCode = `function greet(name) {
  console.log("Hello, " + name);
}

greet("World");
`;

const newCode = `function greet(name: string) {
  console.log(\`Hello, \${name}!\`);
}

function farewell(name: string) {
  console.log(\`Goodbye, \${name}!\`);
}

greet("World");
farewell("World");
`;

export const Modified: Story = {
  args: {
    filePath: "src/utils/greet.ts",
    fileStatus: "modified",
    oldContent: oldCode,
    newContent: newCode,
  },
};

export const Added: Story = {
  args: {
    filePath: "src/utils/newFile.ts",
    fileStatus: "added",
    oldContent: "",
    newContent: newCode,
  },
};

export const Deleted: Story = {
  args: {
    filePath: "src/utils/oldFile.ts",
    fileStatus: "deleted",
    oldContent: oldCode,
    newContent: "",
  },
};

export const NoContent: Story = {
  args: {
    filePath: "src/utils/empty.ts",
    fileStatus: "modified",
  },
};
