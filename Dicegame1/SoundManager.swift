//
//  SoundManager.swift
//  Dicegame1
//
//  Created by 陳家和 on 2026/5/5.
//
import Foundation
import UIKit
import AVFoundation

class SoundManager {
    static let shared = SoundManager()
    private var audioEngine: AVAudioEngine
    private var playerNode: AVAudioPlayerNode
    private var audioBuffer: AVAudioPCMBuffer?
    
    init() {
        // 初始化高音量音訊引擎
        self.audioEngine = AVAudioEngine()
        self.playerNode = AVAudioPlayerNode()
        audioEngine.attach(playerNode)
        
        // 生成一個非常響亮、高頻的「金屬敲擊骰子聲」
        let sampleRate: Double = 44100.0
        let duration: Double = 0.04 // 短促有力的撞擊
        let totalSamples = AVAudioFrameCount(sampleRate * duration)
        
        let format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1)!
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: totalSamples) else { return }
        buffer.frameLength = totalSamples
        
        // 數學合成：高頻率正弦波 + 快速衰減（模擬硬質骰子撞擊）
        let channels = buffer.floatChannelData!
        let data = channels[0]
        for frame in 0..<Int(totalSamples) {
            let time = Double(frame) / sampleRate
            // 2500Hz 的高頻清脆聲，穿透力極強
            let frequency = 2500.0
            // 指數衰減，讓聲音瞬間收尾，才不會變成雜音
            let decay = exp(-time * 150.0)
            // 這裡的 0.9 是音量振幅（接近滿格最大聲）
            data[frame] = Float(sin(2.0 * .pi * frequency * time) * decay * 0.9)
        }
        
        self.audioBuffer = buffer
        audioEngine.connect(playerNode, to: audioEngine.mainMixerNode, format: format)
        
        // 解鎖最大音量：將混音器增益調到最大
        audioEngine.mainMixerNode.outputVolume = 1.0
        
        try? audioEngine.start()
    }
    
    // 擲骰子時被重複呼叫的單次撞擊聲（現在變得非常響亮！）
    func playSingleTick() {
        guard let buffer = audioBuffer else { return }
        
        // 如果正在播，先停掉重啟，這樣連續「噠噠噠」才會清脆
        if playerNode.isPlaying {
            playerNode.stop()
        }
        
        playerNode.scheduleBuffer(buffer, at: nil, options: .interrupts, completionHandler: nil)
        playerNode.play()
        
        // 搭配最重感的震動，讓手掌和耳朵同步感受到大聲
        let impact = UIImpactFeedbackGenerator(style: .heavy)
        impact.impactOccurred()
    }
    
    // 遊戲結束（骰子全拿光）的強烈震動提醒
    func playGameOverVibration() {
        let generator = UINotificationFeedbackGenerator()
        generator.prepare()
        generator.notificationOccurred(.error)
    }
}
