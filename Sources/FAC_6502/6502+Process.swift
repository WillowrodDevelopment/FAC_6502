//
//  File.swift
//  FAC_6502
//
//  Created by Mike Hall on 14/03/2025.
//

import Foundation

public extension FAC_6502 {
    func process() async{
        shouldProcess = true
        //resetProcessor()
        //standard()
        while shouldProcess {
            if processorSpeed == .paused || isAppInBackground {
                // Paused / backgrounded: show the static frame and idle at ~1 FPS.
                // No display() call — the last rendered frame stays on screen.
                try? await Task.sleep(nanoseconds: 1_000_000_000)
            } else {
                await preProcess()
                 await fetchAndExecute()
                await postProcess()
            }
            
        }
#if DEBUG
        print("Process complete")
#endif
    }
    
    func render() async {
        if processorSpeed != .paused {
            let now = Date().timeIntervalSince1970
            pacer.setPeriod(1.0 / Double(processorSpeed.rawValue), now: now)
            let sleep = pacer.nextSleep(now: now)
            if sleep > 0 {
                try? await Task.sleep(nanoseconds: UInt64(sleep * 1_000_000_000))
            }
            frameCompleted = false
        }
    //    if controller.processorSpeed != .unrestricted {
            await display()
     //   }
        await handleInterupt()
//        if loggingService.isLoggingProcessor {
//                   loggingService.logProcessor(message: lastPCValues.map{"\($0)"}.joined(separator: "-"))
//                   lastPCValues.removeAll()
//        }
   
    }
    
//    func preProcess() async {
//        if PC == 0xEB63{
//            print("Screen write")
//        }
//    }
//    
//    func postProcess() async {
//        if false {
//            print("")
//        }
//    }
//    
    func standard() async {
        await resume()
    }
    
    func resume() async {
//        print("standard")
//        invalidateTimer()
        processorSpeed = .standard
    }
    
    func pause() async {
//            print("paused")
//        invalidateTimer()
        processorSpeed = .paused
    }
    
    func unrestricted() async {
//        print("unrestricted")
//        invalidateTimer()
//        displayTimer = Timer.scheduledTimer(timeInterval: 0.1, target: self, selector: #selector(fireTimer), userInfo: nil, repeats: true)
//        displayTimer?.fire()
        processorSpeed = .unrestricted
    }
    
    func invalidateTimer() async {
//        displayTimer?.invalidate()
//        displayTimer = nil
    }
    
    @objc func fireTimer() async {
     //   display()
    }
    
    func reboot() async {
//        await pause()
//        shouldProcess = false
//        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) { // Change `2.0` to the desired number of seconds.
//            self.startProcess()
//        }
    }
}
