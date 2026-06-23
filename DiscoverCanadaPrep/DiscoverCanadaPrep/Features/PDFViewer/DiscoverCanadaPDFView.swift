//
//  DiscoverCanadaPDFView.swift
//  DiscoverCanadaPrep
//
//  Shows the bundled official Discover Canada PDF, opened to a given page.
//

import SwiftUI
import PDFKit

struct DiscoverCanadaPDFView: View {
    let page: Int?
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            PDFKitView(page: page)
                .ignoresSafeArea(edges: .bottom)
                .navigationTitle("Discover Canada")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) { Button("Done") { dismiss() } }
                }
        }
    }
}

private struct PDFKitView: UIViewRepresentable {
    let page: Int?

    func makeUIView(context: Context) -> PDFView {
        let view = PDFView()
        view.autoScales = true
        view.displayMode = .singlePageContinuous
        view.displayDirection = .vertical
        view.backgroundColor = .systemBackground
        if let url = Bundle.main.url(forResource: "DiscoverCanada", withExtension: "pdf"),
           let document = PDFDocument(url: url) {
            view.document = document
            goToPage(view, document: document)
        }
        return view
    }

    func updateUIView(_ uiView: PDFView, context: Context) {}

    private func goToPage(_ view: PDFView, document: PDFDocument) {
        guard let page, page > 0 else { return }
        // The guide's printed page numbers line up closely with the PDF's pages.
        let targetIndex = min(max(page - 1, 0), document.pageCount - 1)
        if let pdfPage = document.page(at: targetIndex) {
            DispatchQueue.main.async { view.go(to: pdfPage) }
        }
    }
}
