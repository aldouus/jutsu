import {
  getFileIconName,
  getFolderIconName,
  getIconPath,
} from "@/lib/file-icons";

interface FileTypeIconProps {
  name: string;
  type: "file" | "directory";
  className?: string;
}

export function FileTypeIcon({ name, type, className }: FileTypeIconProps) {
  const iconName =
    type === "directory" ? getFolderIconName(name) : getFileIconName(name);

  return (
    <img
      src={getIconPath(iconName)}
      alt=""
      width={16}
      height={16}
      className={className}
      loading="lazy"
    />
  );
}
