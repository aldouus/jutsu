import type { Meta, StoryObj } from "@storybook/nextjs";
import { Autocomplete as AutocompletePrimitive } from "@base-ui-components/react/autocomplete";
import { useState } from "react";
import {
  Autocomplete,
  AutocompleteInput,
  AutocompletePopup,
  AutocompleteItem,
  AutocompleteList,
  AutocompleteEmpty,
} from "@/components/ui/autocomplete";

const meta = {
  title: "Components/UI/Autocomplete",
  component: Autocomplete,
} satisfies Meta<typeof Autocomplete>;

export default meta;
type Story = StoryObj<typeof meta>;

const fruits = [
  "Apple",
  "Banana",
  "Cherry",
  "Date",
  "Elderberry",
  "Fig",
  "Grape",
];

function FilterableAutocomplete({
  showTrigger,
  showClear,
}: { showTrigger?: boolean; showClear?: boolean }) {
  const [value, setValue] = useState("");
  const { contains } = AutocompletePrimitive.useFilter({
    sensitivity: "base",
  });

  const filtered = value.trim()
    ? fruits.filter((f) => contains(f, value.trim()))
    : fruits;

  return (
    <div className="w-64">
      <Autocomplete
        items={filtered}
        value={value}
        onValueChange={setValue}
      >
        <AutocompleteInput
          placeholder="Search fruits..."
          showTrigger={showTrigger}
          showClear={showClear}
        />
        <AutocompletePopup>
          <AutocompleteList>
            {(fruit: string) => (
              <AutocompleteItem key={fruit} value={fruit}>
                {fruit}
              </AutocompleteItem>
            )}
          </AutocompleteList>
          <AutocompleteEmpty>No results found.</AutocompleteEmpty>
        </AutocompletePopup>
      </Autocomplete>
    </div>
  );
}

export const Default: Story = {
  render: () => <FilterableAutocomplete />,
};

export const WithTrigger: Story = {
  render: () => <FilterableAutocomplete showTrigger />,
};

export const WithClear: Story = {
  render: () => <FilterableAutocomplete showClear />,
};
