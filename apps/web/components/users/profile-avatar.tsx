import Link from "next/link";
import type { components } from "@/lib/api/generated/schema";
import { getInitials } from "@/lib/utils";
import { Avatar, AvatarFallback, AvatarImage } from "../ui/avatar";
import { Button } from "../ui/button";

type User = components["schemas"]["JutsuWeb.Schemas.Accounts.UserSchema"];

export function ProfileAvatar({ data }: { data: User }) {
  return (
    <Button
      size="icon"
      className="overflow-clip rounded-[10px]"
      render={
        <Link href={`/${data.username}`}>
          <Avatar className="mt-0.5 size-full rounded-[10px]">
            <AvatarImage
              src={data.avatar_urls?.[0]}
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
