//
//  AsyncS3Image.swift
//  CompanyCamProjectManagement
//
//  SwiftUI view for loading images from S3 asynchronously with caching
//

import SwiftUI

/// A view that loads and displays an image from an S3 URL asynchronously
struct AsyncS3Image: View {
    let url: String
    let contentMode: ContentMode
    var onImageLoaded: ((UIImage) -> Void)?

    @State private var image: UIImage?
    @State private var isLoading = false
    @State private var error: Error?

    init(url: String, contentMode: ContentMode = .fill, onImageLoaded: ((UIImage) -> Void)? = nil) {
        self.url = url
        self.contentMode = contentMode
        self.onImageLoaded = onImageLoaded
    }

    var body: some View {
        Group {
            if let image = image {
                Image(uiImage: image)
                    .resizable()
                    .aspectRatio(contentMode: contentMode)
            } else if isLoading {
                ProgressView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if error != nil {
                VStack(spacing: 8) {
                    Image(systemName: "exclamationmark.triangle")
                        .font(.title2)
                        .foregroundColor(.red)
                    Text("Failed to load")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                Color.clear
            }
        }
        .task {
            await loadImage()
        }
    }

    private func loadImage() async {
        guard !url.isEmpty else { return }

        isLoading = true
        error = nil

        do {
            let loadedImage = try await S3ImageCache.shared.image(for: url)
            await MainActor.run {
                self.image = loadedImage
                self.isLoading = false
                onImageLoaded?(loadedImage)
            }
        } catch {
            await MainActor.run {
                self.error = error
                self.isLoading = false
            }
        }
    }
}

/// A view that loads and displays a thumbnail image from S3 with placeholder
struct S3ImageThumbnail: View {
    let url: String
    let size: CGSize

    @State private var image: UIImage?
    @State private var isLoading = false

    var body: some View {
        Group {
            if let image = image {
                Image(uiImage: image)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .frame(width: size.width, height: size.height)
                    .clipped()
            } else if isLoading {
                ZStack {
                    Color.gray.opacity(0.2)
                    ProgressView()
                }
                .frame(width: size.width, height: size.height)
            } else {
                ZStack {
                    Color.gray.opacity(0.2)
                    Image(systemName: "photo")
                        .foregroundColor(.gray)
                        .font(.title2)
                }
                .frame(width: size.width, height: size.height)
            }
        }
        .task {
            await loadImage()
        }
    }

    private func loadImage() async {
        guard !url.isEmpty else {
            print("⚠️ S3ImageThumbnail: URL is empty, showing placeholder")
            return
        }

        print("🔄 S3ImageThumbnail: Loading image from URL: \(url)")
        isLoading = true

        do {
            let loadedImage = try await S3ImageCache.shared.image(for: url)
            await MainActor.run {
                self.image = loadedImage
                self.isLoading = false
                print("✅ S3ImageThumbnail: Successfully loaded image from: \(url)")
            }
        } catch {
            await MainActor.run {
                self.isLoading = false
                print("❌ S3ImageThumbnail: Failed to load image from: \(url) - Error: \(error.localizedDescription)")
            }
        }
    }
}

#Preview {
    VStack {
        AsyncS3Image(
            url: "https://example.com/photo.jpg",
            contentMode: .fit
        )
        .frame(height: 200)

        S3ImageThumbnail(
            url: "https://example.com/photo.jpg",
            size: CGSize(width: 100, height: 100)
        )
    }
}
