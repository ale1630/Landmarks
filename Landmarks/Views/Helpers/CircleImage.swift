/*
 See the LICENSE.txt file for this sample’s licensing information.
 
 Abstract:
 A view that clips an image to a circle and adds a stroke and shadow.
 */

import SwiftUI

struct CircleImage: View {
    var image: Image
    
    var body: some View {
        image
            .clipShape(Circle())
            .overlay {
                Circle().stroke(.paper, lineWidth: 4)
            }
            .shadow(color: .ink.opacity(0.25), radius: 8, y: 4)
    }
}

#Preview {
    CircleImage(image: Image("turtlerock"))
}
