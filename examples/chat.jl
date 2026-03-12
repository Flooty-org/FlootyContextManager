using FlootyContextManager
using FlootyStreams
using FlootyAbstract: create_provider_instance, create_message, create_embedder

# Basic Context Management
provider = create_provider_instance(:ollama)
store = ContextStore()

# Add messages
add_message!(store, create_message(provider, "user", "Hello, my name is Alice!"))
add_message!(store, create_message(provider, "assistant", "Hi Alice! Nice to meet you."))
add_message!(store, create_message(provider, "user", "What's my name?"))

# View context
get_messages(store)

# Context with embeddings
embedder = create_embedder(provider, "embeddinggemma:latest")
store_emb = ContextStore(embedder=embedder, use_embeddings=true)

add_message!(store_emb, create_message(provider, "user", "The sky is blue."))
add_message!(store_emb, create_message(provider, "assistant", "Correct!"))

# See messages with embeddings
for cm in get_full_history(store_emb)
    println("[$(cm.message.role)] dim: $(length(cm.embedding))")
end

# Context algorithms
model_info = ModelContextInfo("qwen3.5:cloud", 4096, max_output_tokens=512, reserved_tokens=256)

# Get last 2 messages
get_context(store, SimpleStack(max_messages=2))

# Get all messages
get_context(store, InfStack())

# Filter by role
get_context(store, InfStack(role_filter=["user"]))

# Estimate tokens
estimate_tokens("Hello, world!")
