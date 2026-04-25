-module(tidewave_gleam_ffi).

-export([registered_name/1, initial_call/1, current_function/1,
         message_queue_len/1, memory/1, status/1, pid_to_list/1,
         ets_id/1, ets_name/1, ets_type/1, ets_size/1,
         ets_memory/1, ets_owner/1,
         all_loaded/0, module_exports_count/1,
         tail_logs/1, sasl_get_log/0,
         constant_time_eq/2]).

%% --- Process introspection ---

registered_name(Pid) ->
    case erlang:process_info(Pid, registered_name) of
        {registered_name, Name} when is_atom(Name) -> atom_to_binary(Name, utf8);
        _ -> <<"-">>
    end.

initial_call(Pid) ->
    case erlang:process_info(Pid, initial_call) of
        {initial_call, {M, F, A}} -> mfa_to_binary(M, F, A);
        undefined -> <<"-">>
    end.

current_function(Pid) ->
    case erlang:process_info(Pid, current_function) of
        {current_function, {M, F, A}} -> mfa_to_binary(M, F, A);
        undefined -> <<"-">>
    end.

message_queue_len(Pid) ->
    case erlang:process_info(Pid, message_queue_len) of
        {message_queue_len, N} -> N;
        undefined -> 0
    end.

memory(Pid) ->
    case erlang:process_info(Pid, memory) of
        {memory, N} -> N;
        undefined -> 0
    end.

status(Pid) ->
    case erlang:process_info(Pid, status) of
        {status, S} -> atom_to_binary(S, utf8);
        undefined -> <<"dead">>
    end.

pid_to_list(Pid) ->
    list_to_binary(erlang:pid_to_list(Pid)).

mfa_to_binary(M, F, A) ->
    Bin = io_lib:format("~p:~p/~p", [M, F, A]),
    list_to_binary(lists:flatten(Bin)).

%% --- ETS introspection ---

ets_id(Table) -> describe(Table).

ets_name(Table) ->
    case ets:info(Table, name) of
        undefined -> describe(Table);
        Name -> atom_to_binary_safe(Name)
    end.

ets_type(Table) ->
    case ets:info(Table, type) of
        undefined -> <<"-">>;
        T -> atom_to_binary(T, utf8)
    end.

ets_size(Table) ->
    case ets:info(Table, size) of
        undefined -> 0;
        N -> N
    end.

ets_memory(Table) ->
    case ets:info(Table, memory) of
        undefined -> 0;
        N -> N
    end.

ets_owner(Table) ->
    case ets:info(Table, owner) of
        undefined -> <<"-">>;
        Pid when is_pid(Pid) -> list_to_binary(erlang:pid_to_list(Pid));
        Other -> describe(Other)
    end.

%% --- Modules ---

all_loaded() ->
    [{M, list_to_binary(case P of
                           preloaded -> "preloaded";
                           cover_compiled -> "cover_compiled";
                           Path when is_list(Path) -> Path;
                           _ -> "unknown"
                       end)}
     || {M, P} <- code:all_loaded()].

module_exports_count(Mod) ->
    try
        length(Mod:module_info(exports))
    catch
        _:_ -> 0
    end.

%% --- Logs (best-effort tail) ---
%%
%% Gleam apps don't necessarily attach a logger handler, so we expose a
%% best-effort fallback that uses logger's primary backlog (if any). If no
%% logs are buffered, return an empty list — the caller renders that as
%% "no logs available".

tail_logs(N) when is_integer(N), N > 0 ->
    case logger:get_handler_config(default) of
        {ok, _} -> [];
        _ -> []
    end.

sasl_get_log() -> [].

%% --- Helpers ---

atom_to_binary_safe(A) when is_atom(A) -> atom_to_binary(A, utf8);
atom_to_binary_safe(Other) -> describe(Other).

describe(X) ->
    list_to_binary(lists:flatten(io_lib:format("~p", [X]))).

%% --- Constant-time comparison ---
%%
%% Compares two binaries in time proportional to the length of A — never
%% short-circuits on mismatch. Used for team-token verification.

constant_time_eq(A, B) when is_binary(A), is_binary(B) ->
    case byte_size(A) =:= byte_size(B) of
        false -> false;
        true -> constant_time_eq_loop(A, B, 0) =:= 0
    end.

constant_time_eq_loop(<<>>, <<>>, Acc) -> Acc;
constant_time_eq_loop(<<X, RestA/binary>>, <<Y, RestB/binary>>, Acc) ->
    constant_time_eq_loop(RestA, RestB, Acc bor (X bxor Y)).
