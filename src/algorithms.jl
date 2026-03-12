using FlootyAbstract: AbstractMessage, content, role

export AbstractContextAlgorithm, ModelContextInfo
export SimpleStack, InfStack, get_context
export estimate_tokens, available_tokens

abstract type AbstractContextAlgorithm end

struct ModelContextInfo
    model_name::String
    context_window_size::Int
    max_output_tokens::Int
    reserved_tokens::Int
end

function ModelContextInfo(model_name::String, context_window_size::Int;
                          max_output_tokens::Int=0, reserved_tokens::Int=0)
    ModelContextInfo(model_name, context_window_size, max_output_tokens, reserved_tokens)
end

available_tokens(info::ModelContextInfo) = info.context_window_size - info.max_output_tokens - info.reserved_tokens

struct SimpleStack <: AbstractContextAlgorithm
    max_messages::Int
    max_tokens::Int
    role_filter::Union{Set{String}, Nothing}
    model_info::Union{ModelContextInfo, Nothing}
end

function SimpleStack(;max_messages::Int=10, max_tokens::Int=0, role_filter=nothing, model_info=nothing)
    max_messages < 1 && throw(ArgumentError("max_messages must be at least 1"))
    max_tokens < 0 && throw(ArgumentError("max_tokens must be non-negative"))
    role_filter_set = role_filter === nothing ? nothing : Set{String}(role_filter)
    SimpleStack(max_messages, max_tokens, role_filter_set, model_info)
end

struct InfStack <: AbstractContextAlgorithm
    role_filter::Union{Set{String}, Nothing}
end

function InfStack(;role_filter=nothing)
    role_filter_set = role_filter === nothing ? nothing : Set{String}(role_filter)
    InfStack(role_filter_set)
end

estimate_tokens(text::String) = length(text) ÷ 4

function estimate_tokens(msg::AbstractMessage)
    content_str = content(msg)
    content_str === nothing ? 0 : estimate_tokens(content_str)
end

function estimate_tokens(msgs::Vector{<:AbstractMessage})
    isempty(msgs) && return 0
    sum(estimate_tokens, msgs)
end

function filter_by_role(msgs::Vector{ContextMessage}, role_filter::Set{String})
    filter(cm -> role(cm.message) in role_filter, msgs)
end

function filter_by_role(msgs::Vector{ContextMessage}, role_filter::Nothing)
    msgs
end

function get_context(store::ContextStore, algorithm::InfStack; query=nothing)
    messages = filter_by_role(store.messages, algorithm.role_filter)
    get_messages(messages)
end

function get_context(store::ContextStore, algorithm::SimpleStack; query=nothing)
    messages = filter_by_role(store.messages, algorithm.role_filter)

    if algorithm.max_tokens > 0 && algorithm.model_info !== nothing
        available = available_tokens(algorithm.model_info)
        selected = ContextMessage[]
        total_tokens = 0

        for msg in reverse(messages)
            msg_tokens = estimate_tokens(msg.message)
            if total_tokens + msg_tokens > available
                break
            end
            pushfirst!(selected, msg)
            total_tokens += msg_tokens
            length(selected) >= algorithm.max_messages && break
        end
        return get_messages(selected)
    else
        n = min(algorithm.max_messages, length(messages))
        return get_messages(messages[end-n+1:end])
    end
end

function get_context(store::ContextStore; limit::Int=10)
    n = min(limit, message_count(store))
    n <= 0 && return AbstractMessage[]
    get_messages(store.messages[end-n+1:end])
end
