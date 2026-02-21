defmodule Jutsu.Actions.ConnectRPC.Protobuf do
  @moduledoc false

  # Connect-RPC uses a 5-byte envelope framing:
  # byte 0: flags (0 = normal, 2 = end-of-stream trailer)
  # bytes 1-4: big-endian uint32 message length

  def decode_envelope(<<flags::8, length::32-big, payload::binary-size(length), _rest::binary>>) do
    {:ok, flags, payload}
  end

  def decode_envelope(<<flags::8, length::32-big, payload::binary>>) when byte_size(payload) >= length do
    <<msg::binary-size(length), _rest::binary>> = payload
    {:ok, flags, msg}
  end

  def decode_envelope(data) when is_binary(data) and byte_size(data) >= 5 do
    <<_flags::8, length::32-big, _rest::binary>> = data

    if byte_size(data) - 5 >= length do
      <<flags::8, _len::32-big, payload::binary-size(length), _::binary>> = data
      {:ok, flags, payload}
    else
      {:error, :incomplete}
    end
  end

  def decode_envelope(_), do: {:error, :invalid_envelope}

  def encode_envelope(payload, flags \\ 0) when is_binary(payload) do
    <<flags::8, byte_size(payload)::32-big, payload::binary>>
  end

  def decode_request(body, module) do
    case decode_envelope(body) do
      {:ok, _flags, payload} ->
        {:ok, module.decode(payload)}

      {:error, _reason} ->
        # Connect protocol unary requests send raw protobuf without envelope framing.
        # Fall back to decoding the body directly.
        try do
          {:ok, module.decode(body)}
        rescue
          _ -> {:error, :invalid_protobuf}
        end
    end
  end

  def encode_response(struct, opts \\ []) do
    payload = struct.__struct__.encode(struct)

    if Keyword.get(opts, :envelope, false) do
      encode_envelope(payload)
    else
      payload
    end
  end
end
