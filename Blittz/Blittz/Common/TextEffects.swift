import Foundation
import SwiftUI

extension Font {
    static let appLargeTitle = Font.system(size: 44, weight: .black).width(.condensed)
    
    static let appTitle2 = Font.system(size: 24, weight: .heavy).width(.condensed)
}

extension View {
    func titleText() -> some View {
        return self
            .font(.system(size: 44).width(.condensed))
            .fontWeight(.black)
    }
    
    func styledText() -> some View {
        foregroundStyle(
            .styledText
                .shadow(.inner(color: .styledTextShadow, radius: 1, x: 0, y: 1))
                .shadow(.drop(color: .styledTextHighlight, radius: 0.5, x: 0, y: 1))
        )
        .font(.system(size: 60, weight: .black).width(.condensed))
    }
}

extension Font {

}
