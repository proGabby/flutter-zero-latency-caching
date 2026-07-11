const express = require('express');
const http = require('http');
const { Server } = require('socket.io');

const app = express();
const port = process.env.PORT || 8080;

const server = http.createServer(app);
const io = new Server(server, {
  cors: {
    origin: '*',
  }
});

app.get('/health', (req, res) => {
  res.send({ status: 'OK', clientsConnected: io.engine.clientsCount });
});

io.on('connection', (socket) => {
  console.log('Client connected to Socket.io server');

  socket.emit('connection_established', {
    message: 'Connected to Socket.io backend'
  });

  socket.on('request_generation', async () => {
    console.log('Generative AI asset request received. Simulating pipeline...');
    
    // Notify client generation has started
    socket.emit('status_update', {
      status: 'AI Model generating custom asset (Stable Diffusion)...'
    });

    // Simulate model latency (3 seconds)
    await new Promise((resolve) => setTimeout(resolve, 3000));

    // Send back the generated asset image URL
    socket.emit('banner_updated', {
      bannerUrl: 'photo-1618005182384-a83a8bd57fbe?w=600&auto=format&fit=crop&q=80',
      message: 'AI Generation complete! Image URL received.'
    });
  });

  socket.on('disconnect', () => {
    console.log('Client disconnected');
  });
});

server.listen(port, () => {
  console.log(`Socket.io server is running on http://localhost:${port}`);
});
