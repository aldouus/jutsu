defmodule Jutsu.Git.StorageTest do
  use ExUnit.Case, async: false

  alias Jutsu.Git.Storage

  test "rejects urls that escape the storage root" do
    url = "../../../../../../tmp/jutsu-storage-test-pwned"

    assert {:error, :invalid_url} = Storage.validate_repo_url(url)
    assert {:error, :invalid_url} = Storage.safe_repo_path(url)
    assert {:error, :invalid_url} = Storage.init_bare(url)
    assert {:error, :invalid_url} = Storage.delete_repo(url)
    refute File.dir?("/tmp/jutsu-storage-test-pwned.git")
  end

  test "rejects extra slashes, NUL, and dotdot names" do
    assert {:error, :invalid_url} = Storage.validate_repo_url("admin/foo/bar")
    assert {:error, :invalid_url} = Storage.validate_repo_url("admin/../secret")
    assert {:error, :invalid_url} = Storage.validate_repo_url("admin/sec\0ret")
    refute Storage.valid_repo_name?("../escape")
    refute Storage.valid_repo_name?("a/b")
  end

  test "keeps owner/name under the repos root" do
    url = "admin/secret"

    assert :ok = Storage.validate_repo_url(url)
    assert {:ok, path} = Storage.safe_repo_path(url)
    root = Storage.repos_root() |> Path.expand()
    assert path == Path.join([root, "admin", "secret.git"])
    assert String.starts_with?(path, root <> "/")
  end

  test "rejects an owner directory that is a symlink outside the repos root" do
    root = Storage.repos_root() |> Path.expand()
    File.mkdir_p!(root)

    outside =
      Path.join(
        System.tmp_dir!(),
        "jutsu-storage-symlink-out-#{System.unique_integer([:positive])}"
      )

    File.mkdir_p!(outside)
    link = Path.join(root, "linky")
    File.rm_rf!(link)
    File.ln_s!(outside, link)

    try do
      assert {:error, :path_escape} = Storage.safe_repo_path("linky/escaped")
      assert {:error, :path_escape} = Storage.init_bare("linky/escaped")
      refute File.dir?(Path.join(outside, "escaped.git"))
    after
      File.rm_rf!(link)
      File.rm_rf!(outside)
    end
  end
end
