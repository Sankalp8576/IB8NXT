import SwiftUI

struct ShopPhoto: View {
    let data: Data

    var body: some View {
        if let image = UIImage(data: data) {
            Image(uiImage: image)
                .resizable()
                .scaledToFit()
                .frame(maxHeight: 180)
                .clipShape(.rect(cornerRadius: 10))
                .accessibilityLabel("Shop front photo")
        }
    }
}
