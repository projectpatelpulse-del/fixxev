const mongoose = require('mongoose');
mongoose.connect('mongodb+srv://fixxev:y3j2gUSF8sB1FvT1@cluster0.zox9c.mongodb.net/fixxev?retryWrites=true&w=majority&appName=Cluster0', {
    useNewUrlParser: true,
    useUnifiedTopology: true
}).then(async () => {
    const Admin = require('./models/Admin');
    const admin = await Admin.findOne({ email: 'yogesh123@gmail.com' });
    console.log('Found Admin:', admin);
    
    // delete it
    if(admin) {
        await Admin.deleteOne({ email: 'yogesh123@gmail.com' });
        console.log('Deleted successfully.');
    }
    
    process.exit(0);
}).catch(console.error);
