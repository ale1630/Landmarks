//
//  PageViewController.swift
//  Landmarks
//
//  Created by Alessandro Chiesa on 15/03/24.
//  Copyright © 2024 Apple. All rights reserved.
//

import SwiftUI
import UIKit


struct PageViewController<Page: View>: UIViewControllerRepresentable {
    var pages: [Page]
    @Binding var currentPage: Int
    
    
    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }
    
    
    func makeUIViewController(context: Context) -> UIPageViewController {
        let pageViewController = UIPageViewController(
            transitionStyle: .scroll,
            navigationOrientation: .horizontal)
        pageViewController.dataSource = context.coordinator
        pageViewController.delegate = context.coordinator
        
        
        return pageViewController
    }
    
    
    func updateUIViewController(_ pageViewController: UIPageViewController, context: Context) {
        let coordinator = context.coordinator
        coordinator.parent = self

        // 1. Allinea i controller alle pagine: nuovi se cambia il numero, altrimenti aggiorna i contenuti
        if coordinator.controllers.count != pages.count {
            coordinator.controllers = pages.map { UIHostingController(rootView: $0) }
        } else {
            for (controller, page) in zip(coordinator.controllers, pages) {
                controller.rootView = page
            }
        }

        // 2. Se la lista è vuota o l'indice è fuori limite, fermati qui
        guard coordinator.controllers.indices.contains(currentPage) else { return }

        // 3. Cambia pagina solo se non è già quella visibile
        let target = coordinator.controllers[currentPage]
        let visible = pageViewController.viewControllers?.first
        guard visible !== target else { return }

        let visibleIndex = coordinator.controllers.firstIndex { $0 === visible }
        pageViewController.setViewControllers(
            [target],
            direction: currentPage < (visibleIndex ?? 0) ? .reverse : .forward,
            animated: visibleIndex != nil)
    }
    
    
    class Coordinator: NSObject, UIPageViewControllerDataSource, UIPageViewControllerDelegate {
        var parent: PageViewController
        var controllers = [UIHostingController<Page>]()
        
        
        init(_ pageViewController: PageViewController) {
            parent = pageViewController
            controllers = parent.pages.map { UIHostingController(rootView: $0) }
        }
        
        
        func pageViewController(
            _ pageViewController: UIPageViewController,
            viewControllerBefore viewController: UIViewController) -> UIViewController?
        {
            guard controllers.count > 1,
                  let index = controllers.firstIndex(where: { $0 === viewController }) else {
                return nil
            }
            if index == 0 {
                return controllers.last
            }
            return controllers[index - 1]
        }
        
        
        func pageViewController(
            _ pageViewController: UIPageViewController,
            viewControllerAfter viewController: UIViewController) -> UIViewController?
        {
            guard controllers.count > 1,
                  let index = controllers.firstIndex(where: { $0 === viewController }) else {
                return nil
            }
            if index + 1 == controllers.count {
                return controllers.first
            }
            return controllers[index + 1]
        }
        
        
        func pageViewController(
            _ pageViewController: UIPageViewController,
            didFinishAnimating finished: Bool,
            previousViewControllers: [UIViewController],
            transitionCompleted completed: Bool) {
                if completed,
                   let visibleViewController = pageViewController.viewControllers?.first,
                   let index = controllers.firstIndex(where: { $0 === visibleViewController }) {
                    parent.currentPage = index
                }
            }
    }
}
