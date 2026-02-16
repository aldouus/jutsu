defmodule Jutsu.Accounts do
  @moduledoc """
  The Accounts context.
  """

  import Ecto.Query, warn: false
  alias Jutsu.Repo

  alias Jutsu.Accounts.User

  @doc """
  Returns the list of users.

  ## Examples

      iex> list_users()
      [%User{}, ...]

  """
  def list_users do
    Repo.all(User)
  end

  def list_users_paginated(opts \\ %{}) do
    import Jutsu.Pagination
    limit = cap_limit(Map.get(opts, "limit"))
    cursor = decode_cursor(Map.get(opts, "cursor"))
    base = from(u in User, order_by: [asc: u.inserted_at, asc: u.id], limit: ^(limit + 1))

    q =
      case cursor do
        %{"inserted_at" => iat, "id" => id} ->
          {:ok, dt, _} = DateTime.from_iso8601(iat)
          from u in base, where: u.inserted_at > ^dt or (u.inserted_at == ^dt and u.id > ^id)

        _ ->
          base
      end

    entries = Repo.all(q)

    {page, next_cursor} =
      case length(entries) > limit do
        true ->
          trimmed = Enum.take(entries, limit)
          last = List.last(trimmed)

          {trimmed,
           Jutsu.Pagination.encode_cursor(%{
             "inserted_at" => DateTime.to_iso8601(last.inserted_at),
             "id" => last.id
           })}

        false ->
          {entries, nil}
      end

    %{entries: page, next_cursor: next_cursor}
  end

  @doc """
  Gets a single user.

  Raises `Ecto.NoResultsError` if the User does not exist.

  ## Examples

      iex> get_user!(123)
      %User{}

      iex> get_user!(456)
      ** (Ecto.NoResultsError)

  """
  def get_user!(id), do: Repo.get!(User, id)

  @doc """
  Gets a single user, returning nil if not found.

  ## Examples

      iex> get_user(123)
      %User{}

      iex> get_user(456)
      nil

  """
  def get_user(id), do: Repo.get(User, id)

  @doc """
  Creates a user.

  ## Examples

      iex> create_user(%{field: value})
      {:ok, %User{}}

      iex> create_user(%{field: bad_value})
      {:error, %Ecto.Changeset{}}

  """
  def create_user(attrs \\ %{}) do
    %User{}
    |> User.registration_changeset(attrs)
    |> Repo.insert()
  end

  @doc """
  Gets a single user by username.

  Returns 'nil' if no user is found.

  ## Examples

      iex> get_user_by_username("johndoe")
      %User{}

      iex> get_user_by_username("unknown")
      nil
  """
  def get_user_by_username(username) do
    Repo.get_by(User, username: username)
  end

  @doc """
  Gets a single user by email address.

  Returns 'nil' if no user is found.

  ## Examples

      iex> get_user_by_email("user@example.com")
      %User{}

      iex> get_user_by_email("unknown@example.com")
      nil
  """
  def get_user_by_email(email) do
    Repo.get_by(User, email: email)
  end

  @doc """
  Gets a single user by email verification token.
  """
  def get_user_by_email_verification_token(token) do
    Repo.get_by(User, email_verification_token: token)
  end

  @doc """
  Gets a single user by password reset token.
  """
  def get_user_by_password_reset_token(token) do
    Repo.get_by(User, password_reset_token: token)
  end

  @doc """
  Updates a user.

  ## Examples

      iex> update_user(user, %{field: new_value})
      {:ok, %User{}}

      iex> update_user(user, %{field: bad_value})
      {:error, %Ecto.Changeset{}}

  """
  def update_user(%User{} = user, attrs) do
    user
    |> User.update_changeset(attrs)
    |> Repo.update()
  end

  @doc """
  Updates a user's avatar timestamp.
  """
  def update_user_avatar(%User{} = user, attrs) do
    user
    |> User.avatar_changeset(attrs)
    |> Repo.update()
  end

  @doc """
  Deletes a user.

  ## Examples

      iex> delete_user(user)
      {:ok, %User{}}

      iex> delete_user(user)
      {:error, %Ecto.Changeset{}}

  """
  def delete_user(%User{} = user) do
    Repo.delete(user)
  end

  @doc """
  Returns an `%Ecto.Changeset{}` for tracking user changes.

  ## Examples

      iex> change_user(user)
      %Ecto.Changeset{data: %User{}}

  """
  def change_user(%User{} = user, attrs \\ %{}) do
    User.changeset(user, attrs)
  end

  alias Jutsu.Accounts.Team

  @doc """
  Returns the list of teams.

  ## Examples

      iex> list_teams()
      [%Team{}, ...]

  """
  def list_teams do
    Repo.all(Team)
  end

  def list_teams_paginated(opts \\ %{}) do
    import Jutsu.Pagination
    limit = cap_limit(Map.get(opts, "limit"))
    cursor = decode_cursor(Map.get(opts, "cursor"))
    base = from(t in Team, order_by: [asc: t.inserted_at, asc: t.id], limit: ^(limit + 1))

    q =
      case cursor do
        %{"inserted_at" => iat, "id" => id} ->
          {:ok, dt, _} = DateTime.from_iso8601(iat)
          from t in base, where: t.inserted_at > ^dt or (t.inserted_at == ^dt and t.id > ^id)

        _ ->
          base
      end

    entries = Repo.all(q)

    {page, next_cursor} =
      case length(entries) > limit do
        true ->
          trimmed = Enum.take(entries, limit)
          last = List.last(trimmed)

          {trimmed,
           Jutsu.Pagination.encode_cursor(%{
             "inserted_at" => DateTime.to_iso8601(last.inserted_at),
             "id" => last.id
           })}

        false ->
          {entries, nil}
      end

    %{entries: page, next_cursor: next_cursor}
  end

  @doc """
  Gets a single team.

  Raises `Ecto.NoResultsError` if the Team does not exist.

  ## Examples

      iex> get_team!(123)
      %Team{}

      iex> get_team!(456)
      ** (Ecto.NoResultsError)

  """
  def get_team!(id), do: Repo.get!(Team, id)

  @doc """
  Creates a team.

  ## Examples

      iex> create_team(%{field: value})
      {:ok, %Team{}}

      iex> create_team(%{field: bad_value})
      {:error, %Ecto.Changeset{}}

  """
  def create_team(attrs \\ %{}) do
    %Team{}
    |> Team.changeset(attrs)
    |> Repo.insert()
  end

  @doc """
  Updates a team.

  ## Examples

      iex> update_team(team, %{field: new_value})
      {:ok, %Team{}}

      iex> update_team(team, %{field: bad_value})
      {:error, %Ecto.Changeset{}}

  """
  def update_team(%Team{} = team, attrs) do
    team
    |> Team.changeset(attrs)
    |> Repo.update()
  end

  @doc """
  Deletes a team.

  ## Examples

      iex> delete_team(team)
      {:ok, %Team{}}

      iex> delete_team(team)
      {:error, %Ecto.Changeset{}}

  """
  def delete_team(%Team{} = team) do
    Repo.delete(team)
  end

  @doc """
  Returns an `%Ecto.Changeset{}` for tracking team changes.

  ## Examples

      iex> change_team(team)
      %Ecto.Changeset{data: %Team{}}

  """
  def change_team(%Team{} = team, attrs \\ %{}) do
    Team.changeset(team, attrs)
  end

  alias Jutsu.Accounts.TeamMember

  @doc """
  Returns the list of team_members.

  ## Examples

      iex> list_team_members()
      [%TeamMember{}, ...]

  """
  def list_team_members do
    Repo.all(TeamMember)
  end

  @doc """
  Gets a single team_member.

  Raises `Ecto.NoResultsError` if the Team member does not exist.

  ## Examples

      iex> get_team_member!(123)
      %TeamMember{}

      iex> get_team_member!(456)
      ** (Ecto.NoResultsError)

  """
  def get_team_member!(id), do: Repo.get!(TeamMember, id)

  @doc """
  Creates a team_member.

  ## Examples

      iex> create_team_member(%{field: value})
      {:ok, %TeamMember{}}

      iex> create_team_member(%{field: bad_value})
      {:error, %Ecto.Changeset{}}

  """
  def create_team_member(attrs \\ %{}) do
    %TeamMember{}
    |> TeamMember.changeset(attrs)
    |> Repo.insert()
  end

  @doc """
  Updates a team_member.

  ## Examples

      iex> update_team_member(team_member, %{field: new_value})
      {:ok, %TeamMember{}}

      iex> update_team_member(team_member, %{field: bad_value})
      {:error, %Ecto.Changeset{}}

  """
  def update_team_member(%TeamMember{} = team_member, attrs) do
    team_member
    |> TeamMember.changeset(attrs)
    |> Repo.update()
  end

  @doc """
  Deletes a team_member.

  ## Examples

      iex> delete_team_member(team_member)
      {:ok, %TeamMember{}}

      iex> delete_team_member(team_member)
      {:error, %Ecto.Changeset{}}

  """
  def delete_team_member(%TeamMember{} = team_member) do
    Repo.delete(team_member)
  end

  @doc """
  Returns an `%Ecto.Changeset{}` for tracking team_member changes.

  ## Examples

      iex> change_team_member(team_member)
      %Ecto.Changeset{data: %TeamMember{}}

  """
  def change_team_member(%TeamMember{} = team_member, attrs \\ %{}) do
    TeamMember.changeset(team_member, attrs)
  end

  alias Jutsu.Accounts.SSHKey

  def list_ssh_keys_for_user(user_id) do
    from(k in SSHKey, where: k.user_id == ^user_id, order_by: [desc: k.inserted_at])
    |> Repo.all()
  end

  def get_ssh_key!(id), do: Repo.get!(SSHKey, id)

  def get_ssh_key_by_fingerprint(fingerprint) do
    Repo.get_by(SSHKey, fingerprint_sha256: fingerprint)
    |> Repo.preload(:user)
  end

  def create_ssh_key(attrs) do
    %SSHKey{}
    |> SSHKey.changeset(attrs)
    |> Repo.insert()
  end

  def delete_ssh_key(%SSHKey{} = ssh_key) do
    Repo.delete(ssh_key)
  end

  def delete_ssh_key_for_user(id, user_id) do
    case Repo.get_by(SSHKey, id: id, user_id: user_id) do
      nil -> {:error, :not_found}
      key -> Repo.delete(key)
    end
  end

  def update_ssh_key_last_used(%SSHKey{} = ssh_key) do
    ssh_key
    |> Ecto.Changeset.change(last_used_at: DateTime.truncate(DateTime.utc_now(), :second))
    |> Repo.update()
  end

  alias Jutsu.Accounts.UserEmail

  def list_emails_for_user(user_id) do
    from(e in UserEmail,
      where: e.user_id == ^user_id,
      order_by: [desc: e.is_primary, asc: e.inserted_at]
    )
    |> Repo.all()
  end

  def get_user_email!(id), do: Repo.get!(UserEmail, id)

  def get_user_email_for_user(id, user_id) do
    Repo.get_by(UserEmail, id: id, user_id: user_id)
  end

  def create_user_email(attrs) do
    token = :crypto.strong_rand_bytes(32) |> Base.url_encode64(padding: false)

    attrs =
      attrs
      |> Map.put(:verification_token, token)
      |> Map.put(:verification_sent_at, DateTime.truncate(DateTime.utc_now(), :second))

    %UserEmail{}
    |> UserEmail.changeset(attrs)
    |> Repo.insert()
  end

  def delete_user_email(%UserEmail{is_primary: true}), do: {:error, :cannot_delete_primary}

  def delete_user_email(%UserEmail{} = email) do
    Repo.delete(email)
  end

  def verify_user_email(%UserEmail{} = email) do
    email
    |> Ecto.Changeset.change(verified: true, verification_token: nil)
    |> Repo.update()
  end

  def get_user_email_by_verification_token(nil), do: nil

  def get_user_email_by_verification_token(token) do
    Repo.get_by(UserEmail, verification_token: token)
  end

  def list_verified_emails_for_user(user_id) do
    from(e in UserEmail,
      where: e.user_id == ^user_id and e.verified == true,
      select: e.email
    )
    |> Repo.all()
  end

  def get_user_by_verified_email(nil), do: nil

  def get_user_by_verified_email(email) do
    email = String.downcase(email)

    query =
      from e in UserEmail,
        where: e.email == ^email and e.verified == true,
        join: u in assoc(e, :user),
        select: u,
        limit: 1

    Repo.one(query)
  end

  def set_primary_email(user_id, email_id) do
    Ecto.Multi.new()
    |> Ecto.Multi.run(:email, fn _repo, _ ->
      case Repo.get_by(UserEmail, id: email_id, user_id: user_id) do
        nil -> {:error, :not_found}
        %UserEmail{verified: false} -> {:error, :not_verified}
        email -> {:ok, email}
      end
    end)
    |> Ecto.Multi.update_all(:unset_primary, fn _ ->
      from(e in UserEmail, where: e.user_id == ^user_id and e.is_primary == true,
        update: [set: [is_primary: false]])
    end, [])
    |> Ecto.Multi.update(:set_primary, fn %{email: email} ->
      Ecto.Changeset.change(email, is_primary: true)
    end)
    |> Ecto.Multi.update(:update_user, fn %{email: email} ->
      user = Repo.get!(User, user_id)
      Ecto.Changeset.change(user, email: email.email)
    end)
    |> Repo.transaction()
  end

  alias Jutsu.Accounts.UserPreference

  @doc """
  Gets the preferences for a user, creating defaults if none exist.
  """
  def get_user_preferences(user_id) do
    case Repo.get_by(UserPreference, user_id: user_id) do
      nil ->
        %UserPreference{user_id: user_id}
        |> UserPreference.changeset(%{})
        |> Repo.insert()

      preference ->
        {:ok, preference}
    end
  end

  @doc """
  Updates user preferences using an upsert pattern.
  """
  def update_user_preferences(user_id, attrs) do
    case Repo.get_by(UserPreference, user_id: user_id) do
      nil ->
        %UserPreference{user_id: user_id}
        |> UserPreference.changeset(attrs)
        |> Repo.insert()

      preference ->
        preference
        |> UserPreference.changeset(attrs)
        |> Repo.update()
    end
  end
end
