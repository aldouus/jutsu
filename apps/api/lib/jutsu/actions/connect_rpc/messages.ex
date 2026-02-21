defmodule Jutsu.Actions.ConnectRPC.Messages do
  @moduledoc false

  # Ping messages

  defmodule PingRequest do
    use Protobuf, syntax: :proto3
    field :data, 1, type: :string
  end

  defmodule PingResponse do
    use Protobuf, syntax: :proto3
    field :data, 1, type: :string
  end

  # Runner messages

  defmodule RunnerMsg do
    use Protobuf, syntax: :proto3
    field :id, 1, type: :int64
    field :uuid, 2, type: :string
    field :token, 3, type: :string
    field :name, 4, type: :string
    field :status, 5, type: :int32
    field :agent_labels, 6, repeated: true, type: :string, deprecated: true
    field :custom_labels, 7, repeated: true, type: :string, deprecated: true
    field :version, 8, type: :string
    field :labels, 9, repeated: true, type: :string
    field :ephemeral, 10, type: :bool
  end

  defmodule RegisterRequest do
    use Protobuf, syntax: :proto3
    field :name, 1, type: :string
    field :token, 2, type: :string
    field :agent_labels, 3, repeated: true, type: :string, deprecated: true
    field :custom_labels, 4, repeated: true, type: :string, deprecated: true
    field :version, 5, type: :string
    field :labels, 6, repeated: true, type: :string
    field :ephemeral, 7, type: :bool
  end

  defmodule RegisterResponse do
    use Protobuf, syntax: :proto3
    field :runner, 1, type: RunnerMsg
  end

  defmodule DeclareRequest do
    use Protobuf, syntax: :proto3
    field :version, 1, type: :string
    field :labels, 2, repeated: true, type: :string
  end

  defmodule DeclareResponse do
    use Protobuf, syntax: :proto3
    field :runner, 1, type: RunnerMsg
  end

  # Task messages

  defmodule TaskNeed do
    use Protobuf, syntax: :proto3

    defmodule OutputsEntry do
      use Protobuf, map: true, syntax: :proto3
      field :key, 1, type: :string
      field :value, 2, type: :string
    end

    field :outputs, 1, repeated: true, type: OutputsEntry, map: true
    field :result, 2, type: :int32
  end

  defmodule TaskMsg do
    use Protobuf, syntax: :proto3

    defmodule SecretsEntry do
      use Protobuf, map: true, syntax: :proto3
      field :key, 1, type: :string
      field :value, 2, type: :string
    end

    defmodule NeedsEntry do
      use Protobuf, map: true, syntax: :proto3
      field :key, 1, type: :string
      field :value, 2, type: TaskNeed
    end

    defmodule VarsEntry do
      use Protobuf, map: true, syntax: :proto3
      field :key, 1, type: :string
      field :value, 2, type: :string
    end

    field :id, 1, type: :int64
    field :workflow_payload, 2, type: :bytes
    field :context, 3, type: Google.Protobuf.Struct
    field :secrets, 4, repeated: true, type: SecretsEntry, map: true
    field :machine, 5, type: :string, deprecated: true
    field :needs, 6, repeated: true, type: NeedsEntry, map: true
    field :vars, 7, repeated: true, type: VarsEntry, map: true
  end

  defmodule FetchTaskRequest do
    use Protobuf, syntax: :proto3
    field :tasks_version, 1, type: :int64
  end

  defmodule FetchTaskResponse do
    use Protobuf, syntax: :proto3
    field :task, 1, type: TaskMsg
    field :tasks_version, 2, type: :int64
  end

  # Task state messages

  defmodule Timestamp do
    use Protobuf, syntax: :proto3
    field :seconds, 1, type: :int64
    field :nanos, 2, type: :int32
  end

  defmodule StepState do
    use Protobuf, syntax: :proto3
    field :id, 1, type: :int64
    field :result, 2, type: :int32
    field :started_at, 3, type: Timestamp
    field :stopped_at, 4, type: Timestamp
    field :log_index, 5, type: :int64
    field :log_length, 6, type: :int64
  end

  defmodule TaskState do
    use Protobuf, syntax: :proto3

    defmodule StepsEntry do
      use Protobuf, syntax: :proto3
      field :id, 1, type: :int64
      field :result, 2, type: :int32
      field :started_at, 3, type: Timestamp
      field :stopped_at, 4, type: Timestamp
      field :log_index, 5, type: :int64
      field :log_length, 6, type: :int64
    end

    field :id, 1, type: :int64
    field :result, 2, type: :int32
    field :started_at, 3, type: Timestamp
    field :stopped_at, 4, type: Timestamp
    field :steps, 5, repeated: true, type: StepState
  end

  defmodule UpdateTaskRequest do
    use Protobuf, syntax: :proto3

    defmodule OutputsEntry do
      use Protobuf, map: true, syntax: :proto3
      field :key, 1, type: :string
      field :value, 2, type: :string
    end

    field :state, 1, type: TaskState
    field :outputs, 2, repeated: true, type: OutputsEntry, map: true
  end

  defmodule UpdateTaskResponse do
    use Protobuf, syntax: :proto3
    field :state, 1, type: TaskState
    field :sent_outputs, 2, repeated: true, type: :string
  end

  # Log messages

  defmodule LogRow do
    use Protobuf, syntax: :proto3
    field :time, 1, type: Timestamp
    field :content, 2, type: :string
  end

  defmodule UpdateLogRequest do
    use Protobuf, syntax: :proto3
    field :task_id, 1, type: :int64
    field :index, 2, type: :int64
    field :rows, 3, repeated: true, type: LogRow
    field :no_more, 4, type: :bool
  end

  defmodule UpdateLogResponse do
    use Protobuf, syntax: :proto3
    field :ack_index, 1, type: :int64
  end

  # Uses Google.Protobuf.{Value, Struct, ListValue} from the protobuf library

  def to_proto_struct(nil), do: nil

  def to_proto_struct(map) when is_map(map) do
    fields =
      Map.new(map, fn {k, v} ->
        {to_string(k), to_proto_value(v)}
      end)

    %Google.Protobuf.Struct{fields: fields}
  end

  defp to_proto_value(nil), do: %Google.Protobuf.Value{kind: {:null_value, :NULL_VALUE}}
  defp to_proto_value(v) when is_boolean(v), do: %Google.Protobuf.Value{kind: {:bool_value, v}}
  defp to_proto_value(v) when is_number(v), do: %Google.Protobuf.Value{kind: {:number_value, v / 1}}
  defp to_proto_value(v) when is_binary(v), do: %Google.Protobuf.Value{kind: {:string_value, v}}

  defp to_proto_value(v) when is_map(v) do
    %Google.Protobuf.Value{kind: {:struct_value, to_proto_struct(v)}}
  end

  defp to_proto_value(v) when is_list(v) do
    %Google.Protobuf.Value{
      kind: {:list_value, %Google.Protobuf.ListValue{values: Enum.map(v, &to_proto_value/1)}}
    }
  end

  # Enum helpers

  def result_to_status(0), do: "queued"
  def result_to_status(1), do: "success"
  def result_to_status(2), do: "failure"
  def result_to_status(3), do: "cancelled"
  def result_to_status(4), do: "skipped"

  def status_to_result("queued"), do: 0
  def status_to_result("in_progress"), do: 0
  def status_to_result("success"), do: 1
  def status_to_result("failure"), do: 2
  def status_to_result("cancelled"), do: 3
  def status_to_result("skipped"), do: 4

  def runner_status_to_int("offline"), do: 3
  def runner_status_to_int("idle"), do: 1
  def runner_status_to_int("active"), do: 2

  def datetime_to_timestamp(nil), do: nil

  def datetime_to_timestamp(%DateTime{} = dt) do
    unix = DateTime.to_unix(dt)
    %Timestamp{seconds: unix, nanos: 0}
  end

  def timestamp_to_datetime(nil), do: nil
  def timestamp_to_datetime(%Timestamp{seconds: 0}), do: nil

  def timestamp_to_datetime(%Timestamp{seconds: seconds}) do
    DateTime.from_unix!(seconds) |> DateTime.truncate(:second)
  end
end
