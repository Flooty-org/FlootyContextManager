module FlootyContextManager

using FlootyAbstract
using FlootyAbstract: AbstractMessage, AbstractEmbedder, embed, content, role
using FlootyAbstract: AbstractContextStore
using FlootyBase
using FlootyBase: ContextMessage
using StructTypes
using UUIDs

import FlootyAbstract: add_message!, clear_history!

export ContextStore, ContextMessage
export add_message!, clear_history!, get_full_history, get_messages
export last_n_messages, message_count
export AbstractContextAlgorithm, SimpleStack, InfStack, get_context
export ModelContextInfo, available_tokens, estimate_tokens
export enable_embeddings!, disable_embeddings!, embeddings_enabled

include("context.jl")
include("algorithms.jl")

end # module
