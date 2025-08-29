import UIKit
import SwiftUI

class KeyboardViewController: UIInputViewController {
    private var hostingController: UIHostingController<VoiceKeyboardView>?
    
    override func updateViewConstraints() {
        super.updateViewConstraints()
        
        // Set keyboard height
        if let constraint = self.view.constraints.first(where: { $0.firstAttribute == .height }) {
            constraint.constant = 200
        } else {
            self.view.heightAnchor.constraint(equalToConstant: 200).isActive = true
        }
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        print("KeyboardViewController viewDidLoad")
        
        // Request full access if not already granted
        requestFullAccess()
        setupKeyboard()
    }
    
    private func requestFullAccess() {
        // This will prompt user to enable "Allow Full Access" in Settings
        // which is required for opening URLs from keyboard extensions
        guard self.hasFullAccess else {
            print("⚠️ Full access not granted - URL opening may not work")
            return
        }
        print("✓ Full access is granted")
    }
    
    private func setupKeyboard() {
        let keyboardView = VoiceKeyboardView(
            textDocumentProxy: textDocumentProxy,
            extensionContext: extensionContext
        )
        hostingController = UIHostingController(rootView: keyboardView)
        
        guard let hostingController = hostingController else { return }
        
        addChild(hostingController)
        view.addSubview(hostingController.view)
        hostingController.didMove(toParent: self)
        
        // Setup constraints
        hostingController.view.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            hostingController.view.leftAnchor.constraint(equalTo: view.leftAnchor),
            hostingController.view.topAnchor.constraint(equalTo: view.topAnchor),
            hostingController.view.rightAnchor.constraint(equalTo: view.rightAnchor),
            hostingController.view.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
        
        // Set background color
        view.backgroundColor = UIColor.systemBackground
    }
}
