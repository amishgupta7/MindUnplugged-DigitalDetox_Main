# MindUnplugged: Digital Detox (2025)
**Award:** 3rd Place, Congressional App Challenge
  * [Demo Link](https://www.youtube.com/watch?v=Iv9O0UiuJmU)
  * [Source Code](./MindUnplugged-DigitalDetox/)

## Project Overview
MindUnplugged is an AI-powered wellness companion designed to help people build a healthier relationship with their technology. Instead of just tracking screen time, the app uses an **AI Wellness Coach** and **Mood Prediction Engine** to provide proactive, empathetic support. 

The project was born from seeing my friends constantly glued to their screens, endlessly scrolling through social media, watching videos, or replying to notifications. I wanted to develop AI-powered wellness tools that encourage mindful technology use by providing real-time feedback and personalized recommendations for healthier digital habits.

## Main Functionalities
* **AI Wellness Coach:** Uses Natural Language Processing (NLP) to engage in reflective conversations and provide personalized wellness strategies.
* **Mood Prediction Engine:** Analyzes consistent emotional check-ins to identify triggers and suggest detox challenges before stress peaks.
* **Adaptive Soundscapes:** Uses Apple’s `AVAudioEngine` to procedurally generate real-time, non-looping audio environments (like rain or waves) for focus and sleep.
* **Research-Backed Challenges:** Includes short, guided digital detox tasks based on validated mental health surveys like GAD-7 and PHQ-9.

## Technical Growth & Challenges
Building this app pushed me to master complex frameworks within **SwiftUI** and **Firebase**:
* **Audio Engineering:** I initially struggled with stuttering and buffer issues in `AVAudioEngine`. I solved this by implementing `AVAudioPlayerNode` and `AVAudioMixerNode` to manage real-time audio buffers without looping.
* **Secure Backend:** I architected a Firestore database that handles sensitive mood logs using anonymous authentication to ensure complete user confidentiality.
* **AI Persona:** I designed a prompt-engineering system to ensure the AI coach remains supportive, safe, and context-aware specifically for a teenage audience.

## Building with Privacy & Trust
Because this app deals with personal feelings and mental health, I made these safety choices:
* **Anonymous First:** We use Firebase anonymous authentication so that users can journal and track their moods without having to share their personal identity.
* **Safe AI Conversations:** The AI is carefully "coached" through prompt engineering to align with therapeutic goals and avoid giving harmful advice.
* **Confidentiality:** All journal entries and AI interactions are stored in a secure, private database that only the user can access.

---
