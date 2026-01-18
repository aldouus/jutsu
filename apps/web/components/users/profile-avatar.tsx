import Link from "next/link";
import { getInitials } from "@/lib/utils";
import { Avatar, AvatarFallback, AvatarImage } from "../ui/avatar";
import { Button } from "../ui/button";

interface User {
  avatar_urls?: { [key: string]: string };
  first_name?: string;
  last_name?: string;
  username?: string;
}

export function ProfileAvatar({ data }: { data: User }) {
  return (
    <Button
      size="icon"
      className="overflow-clip rounded-[10px]"
      render={
        <Link href={`/${data.username}`}>
          <Avatar className="mt-0.5 size-full rounded-[10px]">
            <AvatarImage
              src={data.avatar_urls?.["512"] ?? data.avatar_urls?.["64"]}
              alt={`${data.first_name} ${data.last_name}`}
            />
            <AvatarFallback>
              {getInitials(data.first_name, data.last_name)}
            </AvatarFallback>
          </Avatar>
        </Link>
      }
    />
  );
}
