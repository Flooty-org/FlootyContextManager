using UUIDs
using FlootyAbstract: AbstractMessage, AbstractEmbedder

export ContextStore, ContextMessage, add_message!, clear_history!, get_full_history
export enable_embeddings!, disable_embeddings!, embeddings_enabled

struct ContextMessage
    id::UUID
    message::AbstractMessage
    embedding::Union{Vector{Float64}, Nothing}
    timestamp::Float64
    metadata::Dict{String, Any}
end

function ContextMessage(msg::AbstractMessage; embedding=nothing, metadata=Dict{String, Any}())
    ContextMessage(uuid4(), msg, embedding, time(), metadata)
end

mutable struct ContextStore <: AbstractContextStore
    messages::Vector{ContextMessage}
    embedder::Union{AbstractEmbedder, Nothing}
    use_embeddings::Bool
end

StructTypes.StructType(::Type{ContextStore}) = StructTypes.Mutable()

function ContextStore(;embedder=nothing, use_embeddings::Bool=false)
    ContextStore(ContextMessage[], embedder, use_embeddings)
end

embeddings_enabled(store::ContextStore) = store.use_embeddings && store.embedder !== nothing

function add_message!(store::ContextStore, message::AbstractMessage; metadata=Dict{String, Any}())
    embedding = nothing
    if embeddings_enabled(store)
        content_str = FlootyAbstract.content(message)
        if content_str !== nothing
            embedding = embed(store.embedder, content_str)
        end
    end
    ctx_msg = ContextMessage(message; embedding=embedding, metadata=metadata)
    push!(store.messages, ctx_msg)
    return store
end

function add_message!(store::ContextStore, message::ContextMessage)
    push!(store.messages, message)
    return store
end

function clear_history!(store::ContextStore)
    empty!(store.messages)
    return store
end

get_full_history(store::ContextStore) = copy(store.messages)

get_messages(store::ContextStore) = map(cm -> cm.message, store.messages)

get_messages(msgs::Vector{ContextMessage}) = map(cm -> cm.message, msgs)

message_count(store::ContextStore) = length(store.messages)

Base.isempty(store::ContextStore) = isempty(store.messages)

function last_n_messages(store::ContextStore, n::Int)
    n = min(n, length(store.messages))
    n <= 0 && return ContextMessage[]
    store.messages[end-n+1:end]
end
