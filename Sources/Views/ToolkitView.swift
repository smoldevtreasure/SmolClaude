import SwiftUI

struct ToolkitView: View {
    @EnvironmentObject var recipeStore: RecipeStore
    @EnvironmentObject var workspaceStore: WorkspaceStore
    @Binding var showToolkit: Bool
    @State private var selectedCategory: RecipeCategory?
    @State private var selectedRecipe: Recipe?
    @State private var recipeInput: String = ""
    @State private var showingRecipeDetail: Bool = false

    var onRecipeSelected: (Recipe, String?) -> Void

    var body: some View {
        VStack(spacing: 0) {
            // Header
            ToolkitHeader(showToolkit: $showToolkit, selectedCategory: $selectedCategory, showingRecipeDetail: $showingRecipeDetail)

            if showingRecipeDetail, let recipe = selectedRecipe {
                // Recipe detail view
                RecipeDetailView(
                    recipe: recipe,
                    recipeInput: $recipeInput,
                    onStart: {
                        onRecipeSelected(recipe, recipeInput.isEmpty ? nil : recipeInput)
                        showToolkit = false
                    },
                    onBack: {
                        withAnimation(.spring(response: 0.3)) {
                            showingRecipeDetail = false
                            selectedRecipe = nil
                            recipeInput = ""
                        }
                    }
                )
            } else if let category = selectedCategory {
                // Recipe list for selected category
                RecipeListView(
                    category: category,
                    onRecipeSelected: { recipe in
                        withAnimation(.spring(response: 0.3)) {
                            selectedRecipe = recipe
                            showingRecipeDetail = true
                        }
                    }
                )
            } else {
                // Category grid
                CategoryGridView(
                    categories: recipeStore.categories,
                    onCategorySelected: { category in
                        withAnimation(.spring(response: 0.3)) {
                            selectedCategory = category
                        }
                    }
                )
            }
        }
        .background(Color.smolCream)
    }
}

// MARK: - Toolkit Header
struct ToolkitHeader: View {
    @Binding var showToolkit: Bool
    @Binding var selectedCategory: RecipeCategory?
    @Binding var showingRecipeDetail: Bool

    var title: String {
        if showingRecipeDetail {
            return selectedCategory?.name ?? "Recipe"
        } else if selectedCategory != nil {
            return selectedCategory!.name
        }
        return "What can I help with?"
    }

    var body: some View {
        HStack {
            // Back button
            if selectedCategory != nil {
                Button {
                    withAnimation(.spring(response: 0.3)) {
                        if showingRecipeDetail {
                            showingRecipeDetail = false
                        } else {
                            selectedCategory = nil
                        }
                    }
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(.smolOrange)
                }
                .buttonStyle(.plain)
            }

            Text(title)
                .font(.system(size: 16, weight: .semibold))
                .foregroundColor(.smolBrown)

            Spacer()

            // Close button
            Button {
                showToolkit = false
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(.smolBrownLight)
                    .frame(width: 28, height: 28)
                    .background(Color.smolTan.opacity(0.5))
                    .clipShape(Circle())
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(Color.smolBeige.opacity(0.5))
    }
}

// MARK: - Category Grid
struct CategoryGridView: View {
    let categories: [RecipeCategory]
    let onCategorySelected: (RecipeCategory) -> Void

    let columns = [
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12)
    ]

    var body: some View {
        ScrollView {
            LazyVGrid(columns: columns, spacing: 12) {
                ForEach(categories) { category in
                    CategoryCard(category: category)
                        .onTapGesture {
                            onCategorySelected(category)
                        }
                }
            }
            .padding(16)
        }
    }
}

struct CategoryCard: View {
    let category: RecipeCategory

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: category.icon)
                    .font(.system(size: 20))
                    .foregroundColor(category.color)

                Spacer()

                Text("\(category.recipes.count)")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(.smolBrownLight)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 2)
                    .background(Color.smolTan.opacity(0.5))
                    .clipShape(Capsule())
            }

            Text(category.name)
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(.smolBrown)
                .lineLimit(1)

            Text(category.recipes.prefix(2).map { $0.name }.joined(separator: ", "))
                .font(.system(size: 11))
                .foregroundColor(.smolBrownLight)
                .lineLimit(2)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .shadow(color: .black.opacity(0.05), radius: 4, x: 0, y: 2)
    }
}

// MARK: - Recipe List
struct RecipeListView: View {
    let category: RecipeCategory
    let onRecipeSelected: (Recipe) -> Void

    var body: some View {
        ScrollView {
            VStack(spacing: 8) {
                ForEach(category.recipes) { recipe in
                    RecipeRow(recipe: recipe, categoryColor: category.color)
                        .onTapGesture {
                            onRecipeSelected(recipe)
                        }
                }
            }
            .padding(16)
        }
    }
}

struct RecipeRow: View {
    let recipe: Recipe
    let categoryColor: Color

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: recipe.icon)
                .font(.system(size: 18))
                .foregroundColor(categoryColor)
                .frame(width: 36, height: 36)
                .background(categoryColor.opacity(0.15))
                .clipShape(RoundedRectangle(cornerRadius: 8))

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(recipe.name)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundColor(.smolBrown)

                    if recipe.loopEnabled {
                        Image(systemName: "arrow.2.circlepath")
                            .font(.system(size: 9))
                            .foregroundColor(.smolOrange)
                    }

                    if recipe.needsWorkspace {
                        Image(systemName: "folder.fill")
                            .font(.system(size: 9))
                            .foregroundColor(.smolBrownLight)
                    }
                }

                Text(recipe.description)
                    .font(.system(size: 11))
                    .foregroundColor(.smolBrownLight)
                    .lineLimit(2)
            }

            Spacer()

            Image(systemName: "chevron.right")
                .font(.system(size: 12))
                .foregroundColor(.smolTan)
        }
        .padding(12)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .shadow(color: .black.opacity(0.03), radius: 2, x: 0, y: 1)
    }
}

// MARK: - Recipe Detail
struct RecipeDetailView: View {
    @EnvironmentObject var workspaceStore: WorkspaceStore
    let recipe: Recipe
    @Binding var recipeInput: String
    let onStart: () -> Void
    let onBack: () -> Void

    var canStart: Bool {
        // If needs input and no input provided, can't start
        if recipe.inputPlaceholder != nil && recipeInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return false
        }
        // If needs workspace and no workspace, can't start
        if recipe.needsWorkspace && !workspaceStore.hasWorkspace {
            return false
        }
        return true
    }

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    // Recipe header
                    HStack(spacing: 12) {
                        Image(systemName: recipe.icon)
                            .font(.system(size: 24))
                            .foregroundColor(.smolOrange)
                            .frame(width: 48, height: 48)
                            .background(Color.smolOrange.opacity(0.15))
                            .clipShape(RoundedRectangle(cornerRadius: 12))

                        VStack(alignment: .leading, spacing: 4) {
                            Text(recipe.name)
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundColor(.smolBrown)

                            Text(recipe.description)
                                .font(.system(size: 12))
                                .foregroundColor(.smolBrownLight)
                        }
                    }

                    // Tags
                    HStack(spacing: 8) {
                        if recipe.loopEnabled {
                            RecipeTag(icon: "arrow.2.circlepath", text: "Loop Mode", color: .smolOrange)
                        }
                        if recipe.needsWorkspace {
                            RecipeTag(icon: "folder.fill", text: "Needs Folder", color: .smolBrown)
                        }
                        if recipe.inputPlaceholder != nil {
                            RecipeTag(icon: "text.cursor", text: "Needs Input", color: .blue)
                        }
                    }

                    Divider()
                        .background(Color.smolTan)

                    // Workspace requirement
                    if recipe.needsWorkspace {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Workspace Folder")
                                .font(.system(size: 12, weight: .medium))
                                .foregroundColor(.smolBrown)

                            if workspaceStore.hasWorkspace {
                                HStack {
                                    Image(systemName: "folder.fill")
                                        .foregroundColor(.smolOrange)
                                    Text(workspaceStore.workspaceName)
                                        .font(.system(size: 12))
                                        .foregroundColor(.smolBrown)
                                    Spacer()
                                    Button("Change") {
                                        workspaceStore.selectWorkspace()
                                    }
                                    .font(.system(size: 11))
                                    .foregroundColor(.smolOrange)
                                }
                                .padding(10)
                                .background(Color.smolGreen.opacity(0.1))
                                .clipShape(RoundedRectangle(cornerRadius: 8))
                            } else {
                                Button {
                                    workspaceStore.selectWorkspace()
                                } label: {
                                    HStack {
                                        Image(systemName: "folder.badge.plus")
                                        Text("Select a folder to work with")
                                            .font(.system(size: 12))
                                    }
                                    .foregroundColor(.smolOrange)
                                    .frame(maxWidth: .infinity)
                                    .padding(10)
                                    .background(Color.smolOrange.opacity(0.1))
                                    .clipShape(RoundedRectangle(cornerRadius: 8))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    // Input field
                    if let placeholder = recipe.inputPlaceholder {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Your Input")
                                .font(.system(size: 12, weight: .medium))
                                .foregroundColor(.smolBrown)

                            TextEditor(text: $recipeInput)
                                .font(.system(size: 13))
                                .foregroundColor(.smolBrown)
                                .scrollContentBackground(.hidden)
                                .padding(10)
                                .frame(minHeight: 80, maxHeight: 150)
                                .background(Color.white)
                                .clipShape(RoundedRectangle(cornerRadius: 8))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 8)
                                        .stroke(Color.smolTan, lineWidth: 1)
                                )
                                .overlay(alignment: .topLeading) {
                                    if recipeInput.isEmpty {
                                        Text(placeholder)
                                            .font(.system(size: 13))
                                            .foregroundColor(.smolBrownLight.opacity(0.7))
                                            .padding(.horizontal, 14)
                                            .padding(.vertical, 12)
                                            .allowsHitTesting(false)
                                    }
                                }
                        }
                    }

                    // Loop settings preview
                    if recipe.loopEnabled {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Loop Settings")
                                .font(.system(size: 12, weight: .medium))
                                .foregroundColor(.smolBrown)

                            HStack(spacing: 16) {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Max Iterations")
                                        .font(.system(size: 10))
                                        .foregroundColor(.smolBrownLight)
                                    Text("\(recipe.maxIterations)")
                                        .font(.system(size: 13, weight: .medium))
                                        .foregroundColor(.smolBrown)
                                }

                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Stop Word")
                                        .font(.system(size: 10))
                                        .foregroundColor(.smolBrownLight)
                                    Text(recipe.completionPromise)
                                        .font(.system(size: 13, weight: .medium))
                                        .foregroundColor(.smolBrown)
                                }
                            }
                            .padding(10)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color.smolYellow.opacity(0.15))
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                        }
                    }
                }
                .padding(16)
            }

            // Start button
            VStack(spacing: 8) {
                Button {
                    onStart()
                } label: {
                    HStack {
                        Image(systemName: "play.fill")
                        Text("Start")
                    }
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(canStart ? Color.smolOrange : Color.smolTan)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                }
                .buttonStyle(.plain)
                .disabled(!canStart)

                if !canStart {
                    Text(recipe.needsWorkspace && !workspaceStore.hasWorkspace ? "Please select a folder first" : "Please provide the required input")
                        .font(.system(size: 11))
                        .foregroundColor(.smolBrownLight)
                }
            }
            .padding(16)
            .background(Color.smolBeige.opacity(0.5))
        }
    }
}

struct RecipeTag: View {
    let icon: String
    let text: String
    let color: Color

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: icon)
                .font(.system(size: 9))
            Text(text)
                .font(.system(size: 10, weight: .medium))
        }
        .foregroundColor(color)
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(color.opacity(0.12))
        .clipShape(Capsule())
    }
}

#Preview {
    ToolkitView(showToolkit: .constant(true)) { recipe, input in
        print("Selected: \(recipe.name), input: \(input ?? "none")")
    }
    .environmentObject(RecipeStore())
    .environmentObject(WorkspaceStore())
    .frame(width: 380, height: 500)
}
