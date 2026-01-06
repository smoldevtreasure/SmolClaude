import SwiftUI

// MARK: - Recipe Model
struct Recipe: Identifiable {
    let id = UUID()
    let name: String
    let description: String
    let icon: String
    let promptTemplate: String
    let needsWorkspace: Bool
    let loopEnabled: Bool
    let maxIterations: Int
    let completionPromise: String
    let inputPlaceholder: String?

    init(
        name: String,
        description: String,
        icon: String,
        promptTemplate: String,
        needsWorkspace: Bool = false,
        loopEnabled: Bool = false,
        maxIterations: Int = 10,
        completionPromise: String = "DONE",
        inputPlaceholder: String? = nil
    ) {
        self.name = name
        self.description = description
        self.icon = icon
        self.promptTemplate = promptTemplate
        self.needsWorkspace = needsWorkspace
        self.loopEnabled = loopEnabled
        self.maxIterations = maxIterations
        self.completionPromise = completionPromise
        self.inputPlaceholder = inputPlaceholder
    }
}

// MARK: - Category Model
struct RecipeCategory: Identifiable {
    let id = UUID()
    let name: String
    let icon: String
    let color: Color
    let recipes: [Recipe]
}

// MARK: - Recipe Store
class RecipeStore: ObservableObject {
    @Published var categories: [RecipeCategory] = []
    @Published var selectedRecipe: Recipe?

    init() {
        loadRecipes()
    }

    private func loadRecipes() {
        categories = [
            // File & Storage
            RecipeCategory(
                name: "File & Storage",
                icon: "folder.fill",
                color: .smolOrange,
                recipes: [
                    Recipe(
                        name: "Clear Disk Space",
                        description: "Find and remove large, unused files hogging your storage",
                        icon: "externaldrive.badge.minus",
                        promptTemplate: "Analyze this folder and help me free up disk space. Find large files, old downloads, duplicates, and anything that looks safe to delete. List findings by size and ask before deleting anything.",
                        needsWorkspace: true,
                        loopEnabled: true,
                        maxIterations: 5
                    ),
                    Recipe(
                        name: "Organize Downloads",
                        description: "Sort messy downloads into logical folders",
                        icon: "arrow.down.doc.fill",
                        promptTemplate: "Organize the files in this folder into logical subfolders by type (Documents, Images, Videos, Archives, etc.) and optionally by date. Move each file and report what you did. Ask me before creating any new folder structure.",
                        needsWorkspace: true,
                        loopEnabled: true,
                        maxIterations: 10
                    ),
                    Recipe(
                        name: "Find Duplicates",
                        description: "Detect and remove duplicate files",
                        icon: "doc.on.doc.fill",
                        promptTemplate: "Scan this folder for duplicate files (same name, size, or content). List all duplicates found grouped together, showing file sizes and locations. Ask me which copies to keep before deleting anything.",
                        needsWorkspace: true,
                        loopEnabled: true,
                        maxIterations: 5
                    ),
                    Recipe(
                        name: "Rename Files",
                        description: "Batch rename files with a consistent pattern",
                        icon: "pencil.and.list.clipboard",
                        promptTemplate: "Help me rename the files in this folder. First, show me what's here. Then I'll tell you the naming pattern I want (like adding dates, sequential numbers, or cleaning up names). Preview changes before applying.",
                        needsWorkspace: true,
                        inputPlaceholder: "Describe the naming pattern you want..."
                    )
                ]
            ),

            // Writing & Content
            RecipeCategory(
                name: "Writing & Content",
                icon: "pencil.line",
                color: .smolGreen,
                recipes: [
                    Recipe(
                        name: "Voice Note to Article",
                        description: "Transform rambling voice notes into polished writing",
                        icon: "mic.badge.plus",
                        promptTemplate: "I have a voice note transcription that's messy and rambling. Clean it up into a well-structured article or document. Keep my voice and key points, but organize it logically with clear sections. Here's the transcription:\n\n{{INPUT}}",
                        inputPlaceholder: "Paste your voice note transcription here..."
                    ),
                    Recipe(
                        name: "LinkedIn from Article",
                        description: "Adapt long-form content for LinkedIn",
                        icon: "arrow.triangle.branch",
                        promptTemplate: "Convert this article/content into an engaging LinkedIn post. Make it punchy, add line breaks for readability, include a hook at the start, and end with a question or call-to-action. Keep it under 1300 characters.\n\nOriginal content:\n{{INPUT}}",
                        inputPlaceholder: "Paste the article or content to adapt..."
                    ),
                    Recipe(
                        name: "Draft Job Description",
                        description: "Create complete hiring materials",
                        icon: "person.badge.plus",
                        promptTemplate: "Help me write a job description for this role: {{INPUT}}\n\nInclude: compelling intro, key responsibilities, required qualifications, nice-to-haves, what we offer, and a bit about company culture. Make it engaging, not corporate-speak.",
                        inputPlaceholder: "What role are you hiring for?"
                    ),
                    Recipe(
                        name: "Outline with Research",
                        description: "Create detailed outlines with supporting points",
                        icon: "list.bullet.rectangle",
                        promptTemplate: "Create a detailed outline for an article about: {{INPUT}}\n\nFor each section, include key points to cover, potential examples or data to reference, and questions to answer. Make it comprehensive enough that writing the full piece becomes easy.",
                        loopEnabled: true,
                        maxIterations: 5,
                        inputPlaceholder: "What's the topic?"
                    )
                ]
            ),

            // Research & Analysis
            RecipeCategory(
                name: "Research & Analysis",
                icon: "magnifyingglass",
                color: .blue,
                recipes: [
                    Recipe(
                        name: "Competitor Ad Research",
                        description: "Analyze competitor marketing and messaging",
                        icon: "megaphone.fill",
                        promptTemplate: "Help me research competitor advertising for: {{INPUT}}\n\nI want to understand their messaging angles, value propositions, calls-to-action, and visual styles. Summarize patterns you notice and suggest how we might differentiate.",
                        loopEnabled: true,
                        maxIterations: 8,
                        inputPlaceholder: "What company or product to research?"
                    ),
                    Recipe(
                        name: "Domain Brainstorm",
                        description: "Generate creative domain name ideas",
                        icon: "globe",
                        promptTemplate: "Brainstorm domain name ideas for: {{INPUT}}\n\nGenerate creative options across .com, .io, .co, .app and other TLDs. Consider wordplay, abbreviations, and memorable combinations. For each suggestion, note why it might work well.",
                        inputPlaceholder: "Describe your project or brand..."
                    ),
                    Recipe(
                        name: "Summarize Document",
                        description: "Get key points from long documents",
                        icon: "doc.text.magnifyingglass",
                        promptTemplate: "Summarize this document, extracting the key points, main arguments, and actionable takeaways. Format as bullet points with the most important items first.\n\nDocument:\n{{INPUT}}",
                        inputPlaceholder: "Paste the document text..."
                    ),
                    Recipe(
                        name: "Analyze Patterns",
                        description: "Find patterns in data or feedback",
                        icon: "chart.bar.fill",
                        promptTemplate: "Analyze this data/feedback for patterns and insights: {{INPUT}}\n\nLook for: recurring themes, outliers, trends, contradictions, and actionable insights. Present findings clearly with supporting evidence.",
                        inputPlaceholder: "Paste data or feedback to analyze..."
                    )
                ]
            ),

            // Media & Assets
            RecipeCategory(
                name: "Media & Assets",
                icon: "photo.on.rectangle",
                color: .purple,
                recipes: [
                    Recipe(
                        name: "Process Images",
                        description: "Batch process images (resize, convert, optimize)",
                        icon: "photo.stack.fill",
                        promptTemplate: "Help me process the images in this folder. I want to: {{INPUT}}\n\nShow me what images are here first, then process them according to my needs. Keep originals backed up.",
                        needsWorkspace: true,
                        loopEnabled: true,
                        maxIterations: 10,
                        inputPlaceholder: "What do you want to do? (resize, convert to PNG, optimize...)"
                    ),
                    Recipe(
                        name: "Extract Images from Doc",
                        description: "Pull images out of documents or presentations",
                        icon: "doc.richtext",
                        promptTemplate: "Extract all images from the documents in this folder and save them as separate files. Organize by source document and maintain the best quality possible.",
                        needsWorkspace: true,
                        loopEnabled: true,
                        maxIterations: 5
                    ),
                    Recipe(
                        name: "Convert Audio",
                        description: "Convert audio files between formats",
                        icon: "waveform",
                        promptTemplate: "Convert audio files in this folder. Target format: {{INPUT}}. Maintain quality settings and organize output files clearly.",
                        needsWorkspace: true,
                        inputPlaceholder: "What format? (MP3, WAV, AAC...)"
                    ),
                    Recipe(
                        name: "Organize Photos",
                        description: "Sort photos by date, event, or type",
                        icon: "photo.fill.on.rectangle.fill",
                        promptTemplate: "Organize the photos in this folder into subfolders. Sort them by: {{INPUT}}. Preview the organization plan before moving files.",
                        needsWorkspace: true,
                        loopEnabled: true,
                        maxIterations: 10,
                        inputPlaceholder: "How to sort? (by date, by event, by person...)"
                    )
                ]
            ),

            // Data & Spreadsheets
            RecipeCategory(
                name: "Data & Spreadsheets",
                icon: "tablecells.fill",
                color: .smolYellow,
                recipes: [
                    Recipe(
                        name: "Pick Random Winner",
                        description: "Randomly select entries from a list",
                        icon: "dice.fill",
                        promptTemplate: "I need to randomly pick {{INPUT}} from a list. I'll provide the data. Make the selection fair and verifiable, and show your work.",
                        inputPlaceholder: "How many winners to pick?"
                    ),
                    Recipe(
                        name: "Clean Messy Data",
                        description: "Transform messy data into structured format",
                        icon: "arrow.triangle.2.circlepath",
                        promptTemplate: "Clean and structure this messy data:\n\n{{INPUT}}\n\nStandardize formats, fix inconsistencies, remove duplicates, and output in a clean structured format (CSV or table).",
                        inputPlaceholder: "Paste the messy data..."
                    ),
                    Recipe(
                        name: "Analyze Spreadsheet",
                        description: "Get insights from spreadsheet data",
                        icon: "chart.pie.fill",
                        promptTemplate: "Analyze this spreadsheet data and provide insights:\n\n{{INPUT}}\n\nLook for trends, outliers, key statistics, and actionable findings. Visualize patterns where helpful.",
                        inputPlaceholder: "Paste spreadsheet data (CSV or tab-separated)..."
                    ),
                    Recipe(
                        name: "Generate Sample Data",
                        description: "Create realistic test data",
                        icon: "plus.rectangle.on.rectangle",
                        promptTemplate: "Generate sample/test data for: {{INPUT}}\n\nMake it realistic with appropriate variety. Output as CSV format ready to use.",
                        inputPlaceholder: "Describe the data you need..."
                    )
                ]
            ),

            // Business Ops
            RecipeCategory(
                name: "Business Ops",
                icon: "briefcase.fill",
                color: .smolBrown,
                recipes: [
                    Recipe(
                        name: "Create Hiring Plan",
                        description: "Build a structured recruitment timeline",
                        icon: "person.3.fill",
                        promptTemplate: "Help me create a hiring plan for: {{INPUT}}\n\nInclude: timeline, job posting strategy, interview stages, evaluation criteria, and key milestones. Make it actionable.",
                        loopEnabled: true,
                        maxIterations: 5,
                        inputPlaceholder: "What role(s) and timeline?"
                    ),
                    Recipe(
                        name: "Interview Rubric",
                        description: "Create consistent evaluation frameworks",
                        icon: "checklist",
                        promptTemplate: "Create an interview evaluation rubric for: {{INPUT}}\n\nInclude: key competencies to assess, specific questions for each, scoring criteria, and red/green flags to watch for.",
                        inputPlaceholder: "What role is this for?"
                    ),
                    Recipe(
                        name: "Write Changelog",
                        description: "Create user-friendly release notes",
                        icon: "doc.badge.plus",
                        promptTemplate: "Create user-facing release notes from these changes:\n\n{{INPUT}}\n\nMake it clear, friendly, and focused on user benefits. Group by: New Features, Improvements, Bug Fixes.",
                        inputPlaceholder: "Paste git commits, tickets, or raw notes..."
                    ),
                    Recipe(
                        name: "Meeting Prep",
                        description: "Prepare agenda and talking points",
                        icon: "calendar.badge.clock",
                        promptTemplate: "Help me prepare for a meeting about: {{INPUT}}\n\nCreate: agenda with time allocations, key talking points, questions to ask, potential concerns to address, and desired outcomes.",
                        inputPlaceholder: "What's the meeting about? Who's attending?"
                    )
                ]
            ),

            // Meetings & Comms
            RecipeCategory(
                name: "Meetings & Comms",
                icon: "bubble.left.and.bubble.right.fill",
                color: .cyan,
                recipes: [
                    Recipe(
                        name: "Summarize Transcript",
                        description: "Extract key points from meeting recordings",
                        icon: "text.badge.checkmark",
                        promptTemplate: "Summarize this meeting transcript:\n\n{{INPUT}}\n\nInclude: key decisions made, action items (with owners if mentioned), open questions, and main discussion points.",
                        inputPlaceholder: "Paste the transcript..."
                    ),
                    Recipe(
                        name: "Customer Call Synthesis",
                        description: "Analyze customer calls against hypotheses",
                        icon: "phone.badge.checkmark",
                        promptTemplate: "Analyze these customer call notes against our product hypotheses:\n\nHypotheses: {{INPUT}}\n\nFor each hypothesis, note: supporting evidence, contradicting evidence, and new insights discovered.",
                        loopEnabled: true,
                        maxIterations: 5,
                        inputPlaceholder: "What hypotheses are you testing?"
                    ),
                    Recipe(
                        name: "Draft Email Response",
                        description: "Craft thoughtful email replies",
                        icon: "envelope.fill",
                        promptTemplate: "Help me respond to this email:\n\n{{INPUT}}\n\nContext about what I want to say: [I'll add this]\n\nMake the response professional, clear, and appropriately toned.",
                        inputPlaceholder: "Paste the email you're responding to..."
                    ),
                    Recipe(
                        name: "Feedback Analysis",
                        description: "Analyze team or customer feedback patterns",
                        icon: "person.2.wave.2.fill",
                        promptTemplate: "Analyze this feedback for patterns and actionable insights:\n\n{{INPUT}}\n\nIdentify: common themes, sentiment trends, priority issues, and recommended actions.",
                        inputPlaceholder: "Paste feedback data..."
                    )
                ]
            ),

            // Knowledge & Docs
            RecipeCategory(
                name: "Knowledge & Docs",
                icon: "books.vertical.fill",
                color: .indigo,
                recipes: [
                    Recipe(
                        name: "Document Process",
                        description: "Capture how something works step-by-step",
                        icon: "doc.text.fill",
                        promptTemplate: "Help me document this process: {{INPUT}}\n\nCreate clear step-by-step documentation including: overview, prerequisites, detailed steps, common issues/solutions, and tips.",
                        loopEnabled: true,
                        maxIterations: 5,
                        inputPlaceholder: "What process needs documenting?"
                    ),
                    Recipe(
                        name: "Create Template",
                        description: "Build reusable document templates",
                        icon: "doc.on.clipboard.fill",
                        promptTemplate: "Create a reusable template for: {{INPUT}}\n\nInclude placeholder sections, example content, and instructions for how to fill it out.",
                        inputPlaceholder: "What kind of template?"
                    ),
                    Recipe(
                        name: "Organize Research",
                        description: "Structure scattered notes into themes",
                        icon: "rectangle.3.group.fill",
                        promptTemplate: "Organize these scattered research notes into coherent themes:\n\n{{INPUT}}\n\nGroup by topic, highlight key insights, note contradictions, and suggest areas needing more research.",
                        loopEnabled: true,
                        maxIterations: 5,
                        inputPlaceholder: "Paste your research notes..."
                    ),
                    Recipe(
                        name: "Find Doc Gaps",
                        description: "Identify what's missing in documentation",
                        icon: "doc.badge.ellipsis",
                        promptTemplate: "Review this documentation and identify gaps:\n\n{{INPUT}}\n\nLook for: missing steps, unclear explanations, outdated info, edge cases not covered, and FAQ candidates.",
                        inputPlaceholder: "Paste existing documentation..."
                    )
                ]
            )
        ]
    }

    func selectRecipe(_ recipe: Recipe) {
        selectedRecipe = recipe
    }

    func clearSelection() {
        selectedRecipe = nil
    }
}
