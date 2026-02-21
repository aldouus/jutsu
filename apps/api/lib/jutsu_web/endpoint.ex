defmodule JutsuWeb.Endpoint do
  use Sentry.PlugCapture
  use Phoenix.Endpoint, otp_app: :jutsu

  # The session will be stored in the cookie and signed,
  # this means its contents can be read but not tampered with.
  # Set :encryption_salt if you would also like to encrypt it.
  @session_options [
    store: :cookie,
    key: "_jutsu_key",
    signing_salt: "j5MS1zpD",
    same_site: "Lax"
  ]

  socket "/live", Phoenix.LiveView.Socket,
    websocket: [connect_info: [session: @session_options]],
    longpoll: [connect_info: [session: @session_options]]

  # Serve at "/" the static files from "priv/static" directory.
  #
  # You should set gzip to true if you are running phx.digest
  # when deploying your static files in production.
  plug Plug.Static,
    at: "/",
    from: :jutsu,
    gzip: false,
    only: JutsuWeb.static_paths()

  # Code reloading can be explicitly enabled under the
  # :code_reloader configuration of your endpoint.
  if code_reloading? do
    plug Phoenix.CodeReloader
    plug Phoenix.Ecto.CheckRepoStatus, otp_app: :jutsu
  end

  plug Phoenix.LiveDashboard.RequestLogger,
    param_key: "request_logger",
    cookie_key: "request_logger"

  plug Plug.RequestId
  plug Plug.Telemetry, event_prefix: [:phoenix, :endpoint]

  plug :conditional_parsers

  @parsers_opts Plug.Parsers.init(
    parsers: [:urlencoded, :multipart, :json],
    pass: ["*/*"],
    json_decoder: Phoenix.json_library(),
    length: 10_000_000,
    read_length: 1_000_000,
    read_timeout: 30_000
  )

  # Skip Plug.Parsers for Git HTTP requests to avoid body size limits on large pushes.
  # The Git controller handles body streaming directly.
  defp conditional_parsers(conn, _opts) do
    content_type = Plug.Conn.get_req_header(conn, "content-type") |> List.first("")
    path = conn.request_path || ""

    if String.starts_with?(content_type, "application/proto") or
         String.starts_with?(content_type, "application/x-git-") or
         String.contains?(path, "git-upload-pack") or
         String.contains?(path, "git-receive-pack") or
         String.contains?(path, "/info/refs") do
      conn
    else
      Plug.Parsers.call(conn, @parsers_opts)
    end
  end

  plug Sentry.PlugContext
  plug Plug.MethodOverride
  plug Plug.Head
  plug Plug.Session, @session_options
  plug CORSPlug
  plug JutsuWeb.Router
end
