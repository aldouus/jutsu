defmodule Jutsu.SSH.HostKeys do
  @moduledoc """
  Manages SSH host keys for the SSH daemon.
  Generates and persists ed25519 and RSA host keys on first start.
  """

  require Logger

  @doc """
  Returns the host key directory, ensuring it exists and contains keys.
  Generates keys if they don't exist yet.
  """
  def ensure_host_keys do
    dir = host_key_dir()
    File.mkdir_p!(dir)

    ed25519_path = Path.join(dir, "ssh_host_ed25519_key")
    rsa_path = Path.join(dir, "ssh_host_rsa_key")

    unless File.exists?(ed25519_path) do
      Logger.info("Generating SSH ed25519 host key")
      generate_key(ed25519_path, "ed25519")
    end

    unless File.exists?(rsa_path) do
      Logger.info("Generating SSH RSA host key")
      generate_key(rsa_path, "rsa")
    end

    dir
  end

  @doc """
  Returns the configured host key directory path.
  """
  def host_key_dir do
    ssh_config = Application.get_env(:jutsu, :ssh, [])

    case ssh_config[:host_key_dir] do
      nil ->
        Path.join([:code.priv_dir(:jutsu) |> to_string(), "ssh", "host_keys"])

      path when is_binary(path) ->
        if Path.type(path) == :absolute do
          path
        else
          Path.join([:code.priv_dir(:jutsu) |> to_string(), "..", "..", "..", path])
          |> Path.expand()
        end
    end
  end

  defp generate_key(path, "ed25519") do
    # OTP 28 bug: :public_key.generate_key/1 produces ECPrivateKey with atom version
    # :ecPrivkeyVer1 but :ssh_file expects integer 1, so we use ssh-keygen instead
    {_, 0} = System.cmd("ssh-keygen", ["-t", "ed25519", "-f", path, "-N", "", "-q"])
    File.chmod!(path, 0o600)
  end

  defp generate_key(path, "rsa") do
    rsa_key = :public_key.generate_key({:rsa, 4096, 65537})
    pem_entry = :public_key.pem_entry_encode(:RSAPrivateKey, rsa_key)
    pem = :public_key.pem_encode([pem_entry])
    File.write!(path, pem)
    File.chmod!(path, 0o600)
  end
end
